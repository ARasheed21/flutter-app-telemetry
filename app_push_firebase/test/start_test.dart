import 'dart:async';

import 'package:app_push_firebase/app_push_firebase.dart';
import 'package:app_push_firebase/src/push_service.dart';
import 'package:app_push_firebase/src/start.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  late FakeService service;
  late List<Object> errors;

  setUp(() {
    service = FakeService();
    errors = <Object>[];
  });

  Future<PushMessages> start({Future<PushService> Function()? connect}) =>
      startPush(
        connect: connect ?? () async => service,
        onError: (Object error, _) => errors.add(error),
        patience: const Duration(milliseconds: 20),
      );

  group('taps', () {
    test('the one that started the app waits for a listener', () async {
      service.first = message('1');
      final PushMessages push = await start();
      await pumpEventQueue();
      expect(await push.opened.first, isMessage('1'));
    });

    test('each is reported once, also when Firebase repeats it', () async {
      service.first = message('1');
      final PushMessages push = await start();
      final List<String?> seen = <String?>[];
      push.opened.listen((PushMessage m) => seen.add(m.title));
      await pumpEventQueue();
      service.opened
        ..add(message('1'))
        ..add(message('2'))
        ..add(message('2'))
        ..add(message(null))
        ..add(message(null));
      await pumpEventQueue();
      expect(seen, ['title 1', 'title 2', 'title null', 'title null']);
    });

    test('nothing is lost between two listeners, or told again', () async {
      final PushMessages push = await start();
      service.opened.add(message('1'));
      await pumpEventQueue();
      expect(await push.opened.first, isMessage('1'));
      service.opened.add(message('2'));
      await pumpEventQueue();
      expect(await push.opened.first, isMessage('2'));
    });

    test('a first message that fails does not stop later ones', () async {
      service.firstFails = true;
      final PushMessages push = await start();
      service.opened.add(message('1'));
      expect(await push.opened.first, isMessage('1'));
      expect(errors, hasLength(1));
    });
  });

  test('a message that arrives twice is reported once, and its tap '
      'still counts', () async {
    final PushMessages push = await start();
    final List<PushMessage> arrived = <PushMessage>[];
    push.arrived.listen(arrived.add);
    service.arrived
      ..add(message('1'))
      ..add(message('1'));
    service.opened.add(message('1'));
    await pumpEventQueue();
    expect(arrived.single, isMessage('1'));
    expect(arrived.single.text, 'text 1');
    expect(arrived.single.data, {'id': '1'});
    expect(await push.opened.first, isMessage('1'));
  });

  group('addresses', () {
    test('there is none before register', () async {
      final PushMessages push = await start();
      final List<String> seen = <String>[];
      push.addresses.listen(seen.add);
      service.registered.add('early');
      await pumpEventQueue();
      expect(seen, isEmpty);
      expect(service.calls, isEmpty);
    });

    test('new ones follow, and a new listener hears the current one', () async {
      final PushMessages push = await start();
      final List<String> seen = <String>[];
      push.addresses.listen(seen.add);
      expect(await push.register(), isTrue);
      service.registered
        ..add('a')
        ..add('a')
        ..add('b');
      await pumpEventQueue();
      expect(seen, ['a', 'b']);
      expect(await push.addresses.first, 'b');
    });

    test(
      'none is left after unregister, but register brings it back',
      () async {
        final PushMessages push = await start();
        final List<String> seen = <String>[];
        push.addresses.listen(seen.add);
        await push.register();
        service.registered.add('a');
        await pumpEventQueue();
        expect(await push.unregister(), isTrue);
        service.registered.add('late');
        await pumpEventQueue();
        await push.register();
        service.registered.add('a');
        await pumpEventQueue();
        expect(seen, ['a', 'a']);
      },
    );
  });

  test('a logout and a login right after it reach Firebase in order', () async {
    final PushMessages push = await start();
    service.unregistering = Completer<void>();
    final Future<bool> logout = push.unregister();
    final Future<bool> login = push.register();
    await pumpEventQueue();
    expect(service.calls, ['unregister']);
    service.unregistering!.complete();
    expect(await logout, isTrue);
    expect(await login, isTrue);
    expect(service.calls, ['unregister', 'register']);
  });

  test('says when registering did not work, and goes on', () async {
    final PushMessages push = await start();
    service.registerFails = true;
    expect(await push.register(), isFalse);
    expect(errors, hasLength(1));
    service.registerFails = false;
    expect(await push.register(), isTrue);
  });

  test('permission comes from the phone', () async {
    final PushMessages push = await start();
    expect(await push.permission(), PushPermission.notAsked);
    expect(await push.askPermission(), PushPermission.allowed);
    expect(await push.permission(), PushPermission.allowed);
  });

  test('a question that fails gives the last known answer', () async {
    final PushMessages push = await start();
    service.askFails = true;
    expect(await push.askPermission(), PushPermission.notAsked);
    expect(errors, hasLength(1));
  });

  for (final (String why, Future<PushService> Function() connect)
      in <(String, Future<PushService> Function())>[
        ('fails', () async => throw StateError('no Firebase')),
        ('throws', () => throw StateError('no Firebase')),
        ('never answers', () => Completer<PushService>().future),
      ]) {
    test('the app goes on when Firebase $why', () async {
      final PushMessages push = await start(connect: connect);
      expect(errors, hasLength(1));
      expect(await push.permission(), PushPermission.unavailable);
      expect(await push.askPermission(), PushPermission.unavailable);
      expect(await push.register(), isFalse);
      // An earlier run may have registered, so the app must try again later.
      expect(await push.unregister(), isFalse);
      push.addresses.listen((_) => fail('no address'));
      push.arrived.listen((_) => fail('no message'));
      push.opened.listen((_) => fail('no tap'));
      await pumpEventQueue();
    });
  }
}

ServiceMessage message(String? id) => (
  id: id,
  message: PushMessage(
    title: 'title $id',
    text: 'text $id',
    data: <String, String>{'id': '$id'},
  ),
);

Matcher isMessage(String id) =>
    isA<PushMessage>().having((PushMessage m) => m.title, 'title', 'title $id');

class FakeService implements PushService {
  final List<String> calls = <String>[];
  ServiceMessage? first;
  bool firstFails = false;
  bool registerFails = false;
  bool askFails = false;
  Completer<void>? unregistering;
  PushPermission _permission = PushPermission.notAsked;

  final StreamController<String> registered = StreamController<String>();
  final StreamController<ServiceMessage> arrived =
      StreamController<ServiceMessage>();
  final StreamController<ServiceMessage> opened =
      StreamController<ServiceMessage>();

  @override
  Stream<String> get addresses => registered.stream;
  @override
  Stream<ServiceMessage> get arrivedMessages => arrived.stream;
  @override
  Stream<ServiceMessage> get openedMessages => opened.stream;

  @override
  Future<ServiceMessage?> openedAtStart() async =>
      firstFails ? throw StateError('no first message') : first;

  @override
  Future<PushPermission> permission() async => _permission;

  @override
  Future<PushPermission> askPermission() async =>
      askFails
          ? throw StateError('a question is open')
          : _permission = PushPermission.allowed;

  @override
  Future<void> register() async {
    calls.add('register');
    if (registerFails) throw StateError('offline');
  }

  @override
  Future<void> unregister() async {
    calls.add('unregister');
    await unregistering?.future;
  }
}
