import 'dart:async';

import 'package:app_telemetry/app_telemetry.dart';
import 'package:app_telemetry/testing.dart';
import 'package:test/test.dart';

final class _Event extends AnalyticsEvent {
  const _Event(super.name, [super.parameters]);
}

final class _SaveException implements Exception {
  @override
  String toString() => 'failed, parameters: 12 Nile Street, Cairo';
}

/// Answers each call the way the test wants.
final class _BadSink implements CrashSink, AnalyticsSink {
  _BadSink(this.answer);

  final Future<void> Function() answer;

  @override
  Future<void> setEnabled(bool enabled) => answer();
  @override
  Future<void> addStep(String text) => answer();
  @override
  Future<void> record(
    String error,
    StackTrace? stackTrace, {
    required bool fatal,
  }) => answer();
  @override
  Future<void> send(String name, Map<String, Object> parameters) => answer();
  @override
  Future<void> screen(String name) => answer();
}

void main() {
  late RecordingCrashSink crashes;
  late RecordingAnalyticsSink analytics;
  late Telemetry telemetry;

  Telemetry make({
    bool crashReports = true,
    bool analyticsOn = true,
    String? Function(Object error)? describeError,
  }) => Telemetry(
    crashSink: crashes = RecordingCrashSink(),
    analyticsSink: analytics = RecordingAnalyticsSink(),
    crashReports: crashReports,
    analytics: analyticsOn,
    describeError: describeError,
    console: const NoReporter(),
  );

  setUp(() => telemetry = make());

  group('events', () {
    test('arrive with their name and values', () async {
      telemetry.track(
        const _Event('view_item', {'item_id': 'a', 'price': 2.5}),
      );
      await telemetry.idle;
      expect(analytics.events.single.name, 'view_item');
      expect(analytics.events.single.parameters, {
        'item_id': 'a',
        'price': 2.5,
      });
    });

    for (final (String why, AnalyticsEvent event) in <(String, AnalyticsEvent)>[
      ('capital letters', const _Event('ViewItem')),
      ('a space', const _Event('view item')),
      ('a private word and a space', const _Event('email sent')),
      ('no name', const _Event('')),
      ('41 characters', _Event('a' * 41)),
      ('a reserved start', const _Event('firebase_x')),
      ('a value name with a space', const _Event('x', {'a b': 1})),
      ('a value that is a list', const _Event('x', {'a': <int>[]})),
      ('26 values', _Event('x', {for (int i = 0; i < 26; i++) 'v$i': i})),
      ('a number that is not finite', const _Event('x', {'a': double.nan})),
    ]) {
      test('$why is refused while developing', () {
        expect(() => telemetry.track(event), throwsA(isA<AssertionError>()));
      });
    }

    test('the longest allowed name and 25 values are fine', () async {
      telemetry.track(
        _Event('a' * 40, {for (int i = 0; i < 25; i++) 'v$i': i}),
      );
      await telemetry.idle;
      expect(analytics.events, hasLength(1));
    });

    test('long text is cut, without half a character', () async {
      telemetry.track(_Event('x', {'a': '${'b' * 99}😀'}));
      await telemetry.idle;
      expect(analytics.events.single.parameters['a'], 'b' * 99);
    });

    test('private data is left out', () async {
      telemetry.track(
        const _Event('x', {
          'email': 'a',
          'user_email': 'a',
          'delivery_address': 'a',
          'accessToken': 'a',
          'note': 'write to sara@example.com',
          'item_id': 'b',
        }),
      );
      await telemetry.idle;
      expect(analytics.events.single.parameters, {
        'note': 'write to [removed]',
        'item_id': 'b',
      });
    });
  });

  group('screens', () {
    test('are sent when another one opens', () async {
      telemetry
        ..screen('/cart')
        ..screen('/cart')
        ..screen('/')
        ..screen('/cart');
      await telemetry.idle;
      expect(analytics.screens, ['/cart', '/', '/cart']);
    });

    test('the open one is sent when analytics is switched on', () async {
      telemetry = make(analyticsOn: false)..screen('/cart');
      await telemetry.setEnabled(analytics: true);
      telemetry.screen('/cart');
      await telemetry.idle;
      expect(analytics.screens, ['/cart']);
    });
  });

  group('errors', () {
    test('of the program keep their text', () async {
      telemetry.recordError(StateError('no order for sara@example.com'));
      await telemetry.idle;
      expect(crashes.reports.single.error, contains('no order for [removed]'));
      expect(crashes.reports.single.fatal, isFalse);
    });

    test('of other kinds are sent without their text', () async {
      final StackTrace trace = StackTrace.current;
      telemetry.recordError(_SaveException(), stackTrace: trace);
      await telemetry.idle;
      expect(crashes.reports.single.error, '_SaveException');
      expect(crashes.reports.single.stackTrace, trace);
    });

    test('an argument is not part of the text', () async {
      telemetry.recordError(ArgumentError.value('12 Nile Street', 'address'));
      telemetry.recordError(RangeError.value(5, 'index'));
      await telemetry.idle;
      expect(crashes.reports.first.error, isNot(contains('Nile')));
      expect(crashes.reports.last.error, contains('RangeError'));
    });

    test('are described by the project where it knows them', () async {
      telemetry = make(
        describeError:
            (Object e) =>
                e is _SaveException ? 'Save failed (5) for a@b.co' : null,
      );
      telemetry
        ..recordError(_SaveException())
        ..recordError(const FormatException('secret'));
      await telemetry.idle;
      expect(crashes.reports.first.error, 'Save failed (5) for [removed]');
      expect(crashes.reports.last.error, 'FormatException');
    });

    test('a description that fails is not used', () async {
      telemetry = make(describeError: (Object e) => throw StateError('x'));
      telemetry.recordError(_SaveException());
      await telemetry.idle;
      expect(crashes.reports.single.error, '_SaveException');
    });

    test('uncaught ones are fatal', () async {
      telemetry.recordUncaught(StateError('x'), StackTrace.current);
      await telemetry.idle;
      expect(crashes.reports.single.fatal, isTrue);
    });
  });

  group('steps', () {
    test('hold the context without private data, and no debug lines', () async {
      telemetry
        ..log(AppLogLevel.debug, 'http')
        ..log(
          AppLogLevel.warning,
          'auth.logout',
          context: {'server': 'timeout', 'password': 'x', 'detail': 'a@b.co'},
        )
        ..log(AppLogLevel.info, 'app.start');
      await telemetry.idle;
      expect(crashes.steps, [
        'warning auth.logout {server: timeout, detail: [removed]}',
        'info app.start',
      ]);
    });

    test('tokens in text are removed', () async {
      telemetry
        ..log(AppLogLevel.info, 'Bearer abc.def-1')
        ..log(AppLogLevel.info, 'got eyJhbGci.eyJzdWIi.c2ln now');
      await telemetry.idle;
      expect(crashes.steps, ['info [removed]', 'info got [removed] now']);
    });

    test('nested private data is removed', () async {
      telemetry.log(
        AppLogLevel.info,
        'x',
        context: {
          'order': {'address': 'Nile Street', 'units': 2},
          'lines': [
            {'name': 'Sara', 'n': 1},
          ],
        },
      );
      await telemetry.idle;
      expect(
        crashes.steps.single,
        'info x {order: {units: 2}, lines: [{n: 1}]}',
      );
    });

    test('the context of an error is a step before it', () async {
      telemetry.recordError(StateError('x'), context: {'try': 2});
      await telemetry.idle;
      expect(crashes.steps, ['error {try: 2}']);
      expect(crashes.reports, hasLength(1));
    });
  });

  group('switches', () {
    test('tell both services at the start', () async {
      telemetry = make(crashReports: false);
      await telemetry.idle;
      expect(crashes.enabled, isFalse);
      expect(analytics.enabled, isTrue);
    });

    test('nothing reaches a service that is off', () async {
      await telemetry.setEnabled(crashReports: false, analytics: false);
      telemetry
        ..track(const _Event('x'))
        ..screen('/')
        ..log(AppLogLevel.info, 'x')
        ..recordError(StateError('x'))
        ..recordUncaught(StateError('x'), null);
      await telemetry.idle;
      expect(analytics.events, isEmpty);
      expect(analytics.screens, isEmpty);
      expect(crashes.steps, isEmpty);
      expect(crashes.reports, isEmpty);
    });

    test('one can change without the other', () async {
      await telemetry.setEnabled(analytics: false);
      expect(crashes.enabled, isTrue);
      expect(analytics.enabled, isFalse);
    });
  });

  group('a service that', () {
    Future<void> useAll(Telemetry telemetry) async {
      telemetry
        ..track(const _Event('x'))
        ..screen('/')
        ..log(AppLogLevel.info, 'x')
        ..recordError(StateError('x'))
        ..recordUncaught(StateError('x'), null);
      await telemetry.setEnabled(crashReports: true, analytics: true);
      await telemetry.idle;
    }

    Telemetry withBad(Future<void> Function() answer) {
      final _BadSink sink = _BadSink(answer);
      return Telemetry(
        crashSink: sink,
        analyticsSink: sink,
        crashReports: true,
        analytics: true,
        patience: const Duration(milliseconds: 10),
        console: const NoReporter(),
      );
    }

    test('throws does not disturb the app', () async {
      await useAll(withBad(() => throw StateError('down')));
    });

    test('fails later does not disturb the app', () async {
      await useAll(withBad(() async => throw StateError('down')));
    });

    test('never answers does not hold up what follows', () async {
      await useAll(withBad(() => Completer<void>().future));
    });

    test('is missing is no problem', () async {
      await useAll(
        Telemetry(
          crashReports: true,
          analytics: true,
          console: const NoReporter(),
        ),
      );
    });
  });

  test('calls arrive in their order', () async {
    telemetry
      ..log(AppLogLevel.info, 'a')
      ..log(AppLogLevel.info, 'b')
      ..recordError(StateError('x'));
    await telemetry.idle;
    expect(crashes.calls, ['enabled true', 'info a', 'info b', 'report']);
  });
}
