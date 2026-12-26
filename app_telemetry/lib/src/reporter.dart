import 'private_data.dart';

/// How important a line is.
enum AppLogLevel {
  /// For the console only, never sent.
  debug,

  /// Something normal happened.
  info,

  /// Something went wrong that the app can handle.
  warning,

  /// Something went wrong that somebody should look at.
  error,
}

/// Errors, and the steps that led to them.
abstract interface class Reporter {
  /// Adds a step. It is only sent together with an error that follows.
  void log(AppLogLevel level, String event, {Map<String, Object?> context});

  /// Reports an unexpected error that the app has handled. Expected ones, such
  /// as a missing connection, do not belong here.
  void recordError(
    Object error, {
    StackTrace? stackTrace,
    Map<String, Object?> context,
  });
}

/// Prints to the console.
final class ConsoleReporter implements Reporter {
  /// Prints everything, private data included, for development.
  const ConsoleReporter() : _isRelease = false;

  /// Prints no private data and no debug lines, because a computer that is
  /// connected to the phone can read them.
  const ConsoleReporter.release() : _isRelease = true;

  final bool _isRelease;

  @override
  void log(
    AppLogLevel level,
    String event, {
    Map<String, Object?> context = const <String, Object?>{},
  }) {
    if (_isRelease && level == AppLogLevel.debug) return;
    final String text = _isRelease ? PrivateData.clean(event) : event;
    _print('[${level.name}] $text', context);
  }

  @override
  void recordError(
    Object error, {
    StackTrace? stackTrace,
    Map<String, Object?> context = const <String, Object?>{},
  }) {
    final String text =
        _isRelease ? PrivateData.describeError(error) : '$error';
    _print('[error] $text', context, stackTrace);
  }

  void _print(
    String text,
    Map<String, Object?> context, [
    StackTrace? stackTrace,
  ]) {
    // ignore: avoid_print
    print(
      <String>[
        text,
        if (context.isNotEmpty)
          _isRelease ? PrivateData.describe(context) : '$context',
        if (stackTrace != null) '\n$stackTrace',
      ].join(' '),
    );
  }
}

/// Reports nothing.
final class NoReporter implements Reporter {
  /// For tests with errors on purpose.
  const NoReporter();

  @override
  void log(
    AppLogLevel level,
    String event, {
    Map<String, Object?> context = const <String, Object?>{},
  }) {}

  @override
  void recordError(
    Object error, {
    StackTrace? stackTrace,
    Map<String, Object?> context = const <String, Object?>{},
  }) {}
}
