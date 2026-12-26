/// Sinks that remember what they were given, for the tests of a project.
library;

import 'app_telemetry.dart';

/// An error as the crash service would get it.
typedef RecordedError = ({String error, StackTrace? stackTrace, bool fatal});

/// An event as the analytics service would get it.
typedef RecordedEvent = ({String name, Map<String, Object> parameters});

/// Remembers steps and reports.
final class RecordingCrashSink implements CrashSink {
  /// The last value of [setEnabled].
  bool? enabled;

  /// The texts of [addStep].
  final List<String> steps = <String>[];

  /// The errors of [record].
  final List<RecordedError> reports = <RecordedError>[];

  /// Every call in its order.
  final List<String> calls = <String>[];

  @override
  Future<void> setEnabled(bool enabled) async {
    this.enabled = enabled;
    calls.add('enabled $enabled');
  }

  @override
  Future<void> addStep(String text) async {
    steps.add(text);
    calls.add(text);
  }

  @override
  Future<void> record(
    String error,
    StackTrace? stackTrace, {
    required bool fatal,
  }) async {
    reports.add((error: error, stackTrace: stackTrace, fatal: fatal));
    calls.add('report');
  }
}

/// Remembers events and screens.
final class RecordingAnalyticsSink implements AnalyticsSink {
  /// The last value of [setEnabled].
  bool? enabled;

  /// The events of [send].
  final List<RecordedEvent> events = <RecordedEvent>[];

  /// The names of [screen].
  final List<String> screens = <String>[];

  @override
  Future<void> setEnabled(bool enabled) async => this.enabled = enabled;

  @override
  Future<void> send(String name, Map<String, Object> parameters) async =>
      events.add((name: name, parameters: parameters));

  @override
  Future<void> screen(String name) async => screens.add(name);
}

/// Remembers the events themselves, for tests of code that takes [Analytics].
final class RecordingAnalytics implements Analytics {
  /// The events of [track].
  final List<AnalyticsEvent> events = <AnalyticsEvent>[];

  /// The names of [screen].
  final List<String> screens = <String>[];

  @override
  void track(AnalyticsEvent event) => events.add(event);

  @override
  void screen(String name) => screens.add(name);
}
