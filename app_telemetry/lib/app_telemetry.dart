/// One small contract for crash reports and analytics.
///
/// A project calls [Reporter] and [Analytics]. A service, such as Firebase,
/// implements [CrashSink] and [AnalyticsSink]. [Telemetry] connects the two.
library;

export 'src/analytics.dart';
export 'src/reporter.dart';
export 'src/sinks.dart';
export 'src/telemetry.dart';
