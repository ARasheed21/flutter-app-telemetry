import 'dart:async';

import 'package:app_remote_settings_firebase/app_remote_settings_firebase.dart';
import 'package:app_remote_settings_firebase/src/settings_service.dart';
import 'package:app_remote_settings_firebase/src/start.dart';
import 'package:flutter_test/flutter_test.dart';

const FlagSetting open = FlagSetting('open', builtIn: true);
const TextSetting notice = TextSetting('notice', builtIn: 'none', maxLength: 5);

void main() {
  late FakeService service;
  late List<Object> errors;

  setUp(() {
    service = FakeService();
    errors = <Object>[];
  });

  Future<RemoteSettings> start({Future<SettingsService> Function()? connect}) =>
      startRemoteSettings(
        connect: connect ?? () async => service,
        onError: (Object error, _) => errors.add(error),
        patience: const Duration(milliseconds: 20),
      );

  test('the values of the last run count at once, without waiting for '
      'Firebase', () async {
    service
      ..loaded = <String, String>{'open': 'false'}
      ..fetching = Completer<void>();
    final RemoteSettings settings = await start();
    expect(settings.read(open), isFalse);
    expect(settings.read(notice), 'none');
    expect(errors, isEmpty);
  });

  test('new values arrive in the background, and are told', () async {
    service
      ..published = <String, String>{'open': 'false'}
      ..fetching = Completer<void>();
    final RemoteSettings settings = await start();
    int changes = 0;
    settings.changes.listen((_) => changes++);
    expect(settings.read(open), isTrue);
    service.fetching!.complete();
    await pumpEventQueue();
    expect(settings.read(open), isFalse);
    expect(changes, 1);
  });

  test('the same values again are no change', () async {
    service.loaded = service.published = <String, String>{'open': 'false'};
    final RemoteSettings settings = await start();
    settings.changes.listen((_) => fail('no change'));
    await pumpEventQueue();
    expect(settings.read(open), isFalse);
  });

  test('a published change counts while the app runs', () async {
    final RemoteSettings settings = await start();
    await pumpEventQueue();
    int changes = 0;
    settings.changes.listen((_) => changes++);
    service.publish(<String, String>{'open': 'false'});
    await pumpEventQueue();
    expect(settings.read(open), isFalse);
    service.publish(<String, String>{});
    await pumpEventQueue();
    expect(settings.read(open), isTrue);
    expect(changes, 2);
  });

  test('without a connection the last values stay, and later changes still '
      'count', () async {
    service
      ..loaded = <String, String>{'open': 'false'}
      ..fetchFails = true;
    final RemoteSettings settings = await start();
    await pumpEventQueue();
    expect(errors, hasLength(1));
    expect(settings.read(open), isFalse);

    service.updating.addError(StateError('stream'));
    service.publish(<String, String>{'open': 'true'});
    await pumpEventQueue();
    expect(errors, hasLength(2));
    expect(settings.read(open), isTrue);
  });

  test('a wrong value is not used, and is reported once', () async {
    service.loaded =
        service.published = <String, String>{
          'open': 'ture',
          'notice': 'too long',
        };
    final RemoteSettings settings = await start();
    expect(settings.read(open), isTrue);
    expect(settings.read(open), isTrue);
    expect(settings.read(notice), 'none');
    expect(errors.map((Object e) => (e as WrongSettingValue).name), [
      'open',
      'notice',
    ]);
    expect('${errors.first}', isNot(contains('ture')));

    service.publish(<String, String>{'open': 'flase'});
    await pumpEventQueue();
    expect(settings.read(open), isTrue);
    expect(errors, hasLength(3));
  });

  test('an empty text is a value', () async {
    service.loaded = <String, String>{'notice': ''};
    expect((await start()).read(notice), '');
  });

  test('reading never throws', () async {
    final RemoteSettings settings = await start();
    service.readFails = true;
    expect(settings.read(open), isTrue);
    expect(errors, hasLength(1));
  });

  test('a Firebase that starts too slowly still counts later', () async {
    final Completer<SettingsService> connecting = Completer<SettingsService>();
    service.loaded = <String, String>{'open': 'false'};
    final RemoteSettings settings = await start(
      connect: () => connecting.future,
    );
    expect(errors.single, isA<TimeoutException>());
    expect(settings.read(open), isTrue);

    int changes = 0;
    settings.changes.listen((_) => changes++);
    connecting.complete(service);
    await pumpEventQueue();
    expect(settings.read(open), isFalse);
    expect(changes, 1);

    service.publish(<String, String>{'open': 'true'});
    await pumpEventQueue();
    expect(settings.read(open), isTrue);
    expect(changes, 2);
  });

  test('a Firebase that fails after a slow start is reported too', () async {
    final Completer<SettingsService> connecting = Completer<SettingsService>();
    final RemoteSettings settings = await start(
      connect: () => connecting.future,
    );
    connecting.completeError(StateError('no Firebase'));
    await pumpEventQueue();
    expect(errors, hasLength(2));
    expect(settings.read(open), isTrue);
  });

  for (final (String why, Future<SettingsService> Function() connect)
      in <(String, Future<SettingsService> Function())>[
        ('fails', () async => throw StateError('no Firebase')),
        ('throws', () => throw StateError('no Firebase')),
        ('never answers', () => Completer<SettingsService>().future),
        (
          'cannot read the last values',
          () async => FakeService()..broken = true,
        ),
      ]) {
    test('the built-in values count when Firebase $why', () async {
      final RemoteSettings settings = await start(connect: connect);
      expect(errors, hasLength(1));
      expect(settings.read(open), isTrue);
      expect(settings.read(notice), 'none');
      settings.changes.listen((_) => fail('no change'));
      await pumpEventQueue();
    });
  }
}

/// Firebase, with what the console has, what this phone loaded, and what it
/// uses.
class FakeService implements SettingsService {
  Map<String, String> published = <String, String>{};
  Map<String, String>? loaded;
  Map<String, String> _used = <String, String>{};
  Completer<void>? fetching;
  bool fetchFails = false;
  bool readFails = false;
  bool broken = false;

  final StreamController<void> updating = StreamController<void>();

  void publish(Map<String, String> values) {
    loaded = published = values;
    updating.add(null);
  }

  @override
  Future<bool> activate() async {
    if (broken) throw StateError('broken');
    final Map<String, String>? next = loaded;
    if (next == null || identical(next, _used)) return false;
    _used = next;
    return true;
  }

  @override
  Future<void> fetch() async {
    await fetching?.future;
    if (fetchFails) throw StateError('offline');
    if (published.isNotEmpty) loaded = published;
  }

  @override
  String? value(String name) =>
      readFails ? throw StateError('read') : _used[name];

  @override
  Stream<void> get updates => updating.stream;
}
