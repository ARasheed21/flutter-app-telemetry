import 'dart:async';
import 'dart:ui' show ErrorCallback;

import 'package:app_telemetry/app_telemetry.dart';
import 'package:firebase_core/firebase_core.dart';
import 'package:flutter/foundation.dart';

import 'firebase_sinks.dart';

/// The two services of a [Telemetry].
typedef Sinks = ({CrashSink crashes, AnalyticsSink analytics});

/// Starts Crashlytics and Google Analytics, and reports uncaught errors from
/// then on. Call it once in `main()`, after
/// `WidgetsFlutterBinding.ensureInitialized()`.
///
/// It never throws. When Firebase does not start within three seconds, the
/// result works without it for this run of the app.
///
/// [describeError] may allow more text for errors that the project knows, see
/// [Telemetry]. [options] are needed only without a `google-services.json`.
Future<Telemetry> startFirebaseTelemetry({
  required bool crashReports,
  required bool analytics,
  String? Function(Object error)? describeError,
  FirebaseOptions? options,
}) => startTelemetry(
  connect: () async {
    await Firebase.initializeApp(options: options);
    return (crashes: CrashlyticsSink(), analytics: GoogleAnalyticsSink());
  },
  crashReports: crashReports,
  analytics: analytics,
  describeError: describeError,
);

/// [startFirebaseTelemetry] with any services, for tests.
Future<Telemetry> startTelemetry({
  required Future<Sinks> Function() connect,
  required bool crashReports,
  required bool analytics,
  String? Function(Object error)? describeError,
  Duration patience = const Duration(seconds: 3),
  bool isRelease = !kDebugMode,
  Reporter console =
      kDebugMode ? const ConsoleReporter() : const ConsoleReporter.release(),
}) async {
  Sinks? sinks;
  try {
    sinks = await connect().timeout(patience);
  } on Object catch (error, stackTrace) {
    console.recordError(error, stackTrace: stackTrace);
  }
  final Telemetry telemetry = Telemetry(
    crashReports: crashReports,
    analytics: analytics,
    crashSink: sinks?.crashes,
    analyticsSink: sinks?.analytics,
    describeError: describeError,
    console: console,
  );
  if (sinks != null) _reportUncaught(telemetry, console, isRelease: isRelease);
  await telemetry.idle.timeout(patience, onTimeout: () {});
  return telemetry;
}

void _reportUncaught(
  Telemetry telemetry,
  Reporter console, {
  required bool isRelease,
}) {
  final FlutterExceptionHandler? flutterBefore = FlutterError.onError;
  FlutterError.onError = (FlutterErrorDetails details) {
    // Flutter's own handler prints the whole text, also in a release.
    if (isRelease && flutterBefore == FlutterError.presentError) {
      if (!details.silent) {
        console.recordError(details.exception, stackTrace: details.stack);
      }
    } else {
      flutterBefore?.call(details);
    }
    // Silent ones are expected, such as a photo without a connection.
    if (!details.silent) {
      telemetry.recordUncaught(details.exception, details.stack);
    }
  };
  final ErrorCallback? platformBefore = PlatformDispatcher.instance.onError;
  PlatformDispatcher.instance.onError = (Object error, StackTrace stackTrace) {
    // Unless told that it was handled, Flutter prints the whole text, also in
    // a release.
    if (platformBefore == null || !platformBefore(error, stackTrace)) {
      console.recordError(error, stackTrace: stackTrace);
    }
    telemetry.recordUncaught(error, stackTrace);
    return true;
  };
}
