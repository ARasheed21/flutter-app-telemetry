import 'package:app_telemetry/app_telemetry.dart';
import 'package:firebase_analytics/firebase_analytics.dart';
import 'package:firebase_crashlytics/firebase_crashlytics.dart';

/// Crashlytics as a [CrashSink].
final class CrashlyticsSink implements CrashSink {
  final FirebaseCrashlytics _crashlytics = FirebaseCrashlytics.instance;

  @override
  Future<void> setEnabled(bool enabled) =>
      _crashlytics.setCrashlyticsCollectionEnabled(enabled);

  @override
  Future<void> addStep(String text) => _crashlytics.log(text);

  @override
  Future<void> record(
    String error,
    StackTrace? stackTrace, {
    required bool fatal,
  }) => _crashlytics.recordError(
    error,
    stackTrace,
    fatal: fatal,
    printDetails: false,
  );
}

/// Google Analytics as an [AnalyticsSink].
final class GoogleAnalyticsSink implements AnalyticsSink {
  final FirebaseAnalytics _analytics = FirebaseAnalytics.instance;

  @override
  Future<void> setEnabled(bool enabled) =>
      _analytics.setAnalyticsCollectionEnabled(enabled);

  @override
  Future<void> send(String name, Map<String, Object> parameters) =>
      _analytics.logEvent(name: name, parameters: parameters);

  @override
  Future<void> screen(String name) =>
      _analytics.logScreenView(screenName: name);
}
