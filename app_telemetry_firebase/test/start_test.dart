import 'dart:async';
import 'dart:ui' show ErrorCallback;

import 'package:app_telemetry_firebase/app_telemetry_firebase.dart';
import 'package:app_telemetry_firebase/src/start.dart';
import 'package:app_telemetry_firebase/testing.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  late RecordingCrashSink crashes;
  late RecordingAnalyticsSink analytics;
  late FlutterExceptionHandler? flutterBefore;
  late ErrorCallback? platformBefore;

  setUp(() {
    crashes = RecordingCrashSink();
    analytics = RecordingAnalyticsSink();
    flutterBefore = FlutterError.onError;
    platformBefore = PlatformDispatcher.instance.onError;
  });
  tearDown(() {
    FlutterError.onError = flutterBefore;
    PlatformDispatcher.instance.onError = platformBefore;
  });

  Future<Telemetry> start({
    Future<Sinks> Function()? connect,
    bool crashReports = true,
    bool isRelease = false,
    Reporter console = const NoReporter(),
  }) => startTelemetry(
    connect: connect ?? () async => (crashes: crashes, analytics: analytics),
    crashReports: crashReports,
    analytics: true,
    isRelease: isRelease,
    console: console,
    patience: const Duration(milliseconds: 20),
  );

  test('switches the services as asked before it returns', () async {
    await start(crashReports: false);
    expect(crashes.enabled, isFalse);
    expect(analytics.enabled, isTrue);
  });

  test('reports uncaught errors of the framework and tells the handler '
      'before', () async {
    final List<Object> seen = <Object>[];
    FlutterError.onError = (FlutterErrorDetails d) => seen.add(d.exception);
    final Telemetry telemetry = await start();
    final StateError error = StateError('broken');
    FlutterError.reportError(
      FlutterErrorDetails(exception: error, stack: StackTrace.current),
    );
    await telemetry.idle;
    expect(seen, [error]);
    expect(crashes.reports.single.fatal, isTrue);
    expect(crashes.reports.single.error, contains('broken'));
  });

  test('a release prints only what may be in its log', () async {
    final List<String> printed = <String>[];
    final DebugPrintCallback printBefore = debugPrint;
    debugPrint = (String? text, {int? wrapWidth}) => printed.add('$text');
    addTearDown(() => debugPrint = printBefore);
    FlutterError.onError = FlutterError.presentError;
    await runZoned(
      () async {
        await start(isRelease: true, console: const ConsoleReporter.release());
        FlutterError.reportError(
          const FlutterErrorDetails(
            exception: FormatException('12 Nile Street'),
          ),
        );
      },
      zoneSpecification: ZoneSpecification(
        print: (_, _, _, String line) => printed.add(line),
      ),
    );
    expect(printed.join(), contains('FormatException'));
    expect(printed.join(), isNot(contains('Nile')));
  });

  test('a silent error, such as a photo offline, is not a crash', () async {
    FlutterError.onError = (_) {};
    final Telemetry telemetry = await start();
    FlutterError.reportError(
      const FlutterErrorDetails(exception: 'x', silent: true),
    );
    await telemetry.idle;
    expect(crashes.reports, isEmpty);
  });

  test('reports other uncaught errors and tells the handler before', () async {
    final List<Object> seen = <Object>[];
    PlatformDispatcher.instance.onError = (Object e, _) {
      seen.add(e);
      return true;
    };
    final Telemetry telemetry = await start();
    final StateError error = StateError('broken');
    final bool handled = PlatformDispatcher.instance.onError!(
      error,
      StackTrace.current,
    );
    await telemetry.idle;
    expect(handled, isTrue);
    expect(seen, [error]);
    expect(crashes.reports.single.fatal, isTrue);
  });

  for (final (String why, Future<Sinks> Function() connect)
      in <(String, Future<Sinks> Function())>[
        ('fails', () async => throw StateError('no Firebase')),
        ('throws', () => throw StateError('no Firebase')),
        ('never answers', () => Completer<Sinks>().future),
      ]) {
    test('the app goes on when Firebase $why', () async {
      final Telemetry telemetry = await start(connect: connect);
      telemetry
        ..screen('/')
        ..recordError(StateError('x'));
      await telemetry.idle;
      expect(FlutterError.onError, flutterBefore);
    });
  }

  test('ScreenTracker reports the open screen and each change', () async {
    final RecordingAnalytics seen = RecordingAnalytics();
    final ValueNotifier<String?> route = ValueNotifier<String?>('/');
    final ScreenTracker tracker = ScreenTracker(
      changes: route,
      current: () => route.value,
      analytics: seen,
    );
    route
      ..value = '/orders/:id'
      ..value = null
      ..value = '';
    tracker.dispose();
    route.value = '/cart';
    expect(seen.screens, ['/', '/orders/:id']);
  });
}
