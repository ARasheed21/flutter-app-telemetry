/// A service for crash reports. It gets text that is already free of private
/// data, and may throw or take long: `Telemetry` deals with that.
abstract interface class CrashSink {
  /// Whether the service may collect and send anything.
  Future<void> setEnabled(bool enabled);

  /// Remembers [text] for the next report.
  Future<void> addStep(String text);

  /// Reports [error]. It is [fatal] when nobody caught it.
  Future<void> record(
    String error,
    StackTrace? stackTrace, {
    required bool fatal,
  });
}

/// A service for analytics. It gets valid events without private data, and may
/// throw or take long: `Telemetry` deals with that.
abstract interface class AnalyticsSink {
  /// Whether the service may collect and send anything.
  Future<void> setEnabled(bool enabled);

  /// Counts an event.
  Future<void> send(String name, Map<String, Object> parameters);

  /// Says which screen is open now.
  Future<void> screen(String name);
}
