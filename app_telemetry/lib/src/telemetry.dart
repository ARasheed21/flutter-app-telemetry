import 'dart:async';

import 'analytics.dart';
import 'private_data.dart';
import 'reporter.dart';
import 'sinks.dart';

/// Connects what a project calls with the services behind it, and applies the
/// same rules for all of them:
///
/// - Nothing here throws into the app or makes it wait.
/// - Private data is removed, see the README.
/// - Only valid events are sent. Others stop development with an assertion and
///   are dropped in a release.
/// - A service that is switched off gets nothing.
final class Telemetry implements Reporter, Analytics {
  /// Every project has to say what is on at the start.
  ///
  /// [describeError] may allow more text for errors that the project knows; for
  /// `null` the usual rule applies. A service gets [patience] for each call
  /// before the next one follows.
  Telemetry({
    required bool crashReports,
    required bool analytics,
    CrashSink? crashSink,
    AnalyticsSink? analyticsSink,
    String? Function(Object error)? describeError,
    Duration patience = const Duration(seconds: 5),
    Reporter console = const ConsoleReporter(),
  })  : _crashSink = crashSink,
        _analyticsSink = analyticsSink,
        _describeError = describeError,
        _patience = patience,
        _console = console {
    unawaited(setEnabled(crashReports: crashReports, analytics: analytics));
  }

  /// Only writes to the console, for development.
  Telemetry.console() : this(crashReports: false, analytics: false);

  static final RegExp _validName = RegExp(r'^[a-z][a-z0-9_]{0,39}$');
  static final RegExp _reserved = RegExp('^(firebase_|google_|ga_)');
  static const int _maxParameters = 25;
  static const int _maxText = 100;

  final CrashSink? _crashSink;
  final AnalyticsSink? _analyticsSink;
  final String? Function(Object error)? _describeError;
  final Duration _patience;
  final Reporter _console;

  bool _crashReports = false;
  bool _analytics = false;
  String? _screen;
  Future<void> _last = Future<void>.value();

  /// Completes when everything so far was handed to the services.
  Future<void> get idle => _last;

  /// Switches one or both services on or off, also while the app runs.
  Future<void> setEnabled({bool? crashReports, bool? analytics}) {
    if (crashReports != null) {
      _crashReports = crashReports;
      _enqueue(() => _crashSink?.setEnabled(crashReports));
    }
    if (analytics != null) {
      final bool isNew = analytics && !_analytics;
      _analytics = analytics;
      _enqueue(() => _analyticsSink?.setEnabled(analytics));
      if (_screen case final String screen when isNew) _sendScreen(screen);
    }
    return _last;
  }

  @override
  void log(
    AppLogLevel level,
    String event, {
    Map<String, Object?> context = const <String, Object?>{},
  }) {
    _console.log(level, event, context: context);
    if (level != AppLogLevel.debug) _addStep('${level.name} $event', context);
  }

  @override
  void recordError(
    Object error, {
    StackTrace? stackTrace,
    Map<String, Object?> context = const <String, Object?>{},
  }) {
    _console.recordError(error, stackTrace: stackTrace, context: context);
    if (context.isNotEmpty) _addStep('error', context);
    _record(error, stackTrace, fatal: false);
  }

  /// Reports an error that nobody caught. For the code that starts a service,
  /// not for the app. The console is left to the framework.
  void recordUncaught(Object error, StackTrace? stackTrace) =>
      _record(error, stackTrace, fatal: true);

  @override
  void track(AnalyticsEvent event) {
    final String? problem = _problemOf(event);
    assert(problem == null, 'The event "${event.name}" $problem');
    _console.log(AppLogLevel.debug, 'analytics $event');
    if (problem != null) return;
    _toAnalytics(
      (AnalyticsSink sink) => sink.send(event.name, <String, Object>{
        for (final MapEntry<String, Object> e in event.parameters.entries)
          if (!PrivateData.isPrivate(e.key))
            e.key: switch (e.value) {
              final String text => _cut(PrivateData.clean(text)),
              final Object number => number,
            },
      }),
    );
  }

  @override
  void screen(String name) {
    if (name == _screen) return;
    _screen = name;
    _console.log(AppLogLevel.debug, 'screen $name');
    _sendScreen(name);
  }

  void _sendScreen(String name) =>
      _toAnalytics((AnalyticsSink sink) => sink.screen(_cut(name)));

  void _addStep(String text, Map<String, Object?> context) => _toCrashes(
        (CrashSink sink) => sink.addStep(
          <String>[
            PrivateData.clean(text),
            if (context.isNotEmpty) PrivateData.describe(context),
          ].join(' '),
        ),
      );

  void _record(Object error, StackTrace? stackTrace, {required bool fatal}) =>
      _toCrashes(
        (CrashSink sink) =>
            sink.record(_textOf(error), stackTrace, fatal: fatal),
      );

  String _textOf(Object error) {
    try {
      if (_describeError?.call(error) case final String text) {
        return PrivateData.clean(text);
      }
    } on Object catch (problem, stackTrace) {
      _console.recordError(problem, stackTrace: stackTrace);
    }
    return PrivateData.describeError(error);
  }

  void _toCrashes(Future<void> Function(CrashSink sink) call) {
    final CrashSink? sink = _crashSink;
    if (sink == null || !_crashReports) return;
    _enqueue(() => _crashReports ? call(sink) : null);
  }

  void _toAnalytics(Future<void> Function(AnalyticsSink sink) call) {
    final AnalyticsSink? sink = _analyticsSink;
    if (sink == null || !_analytics) return;
    _enqueue(() => _analytics ? call(sink) : null);
  }

  /// One call after the other, whatever became of those before.
  void _enqueue(Future<void>? Function() call) {
    _last = _last.then((_) async {
      try {
        await call()?.timeout(_patience);
      } on Object catch (error, stackTrace) {
        _console.recordError(error, stackTrace: stackTrace);
      }
    });
  }

  static String? _problemOf(AnalyticsEvent event) {
    final List<String> names = <String>[
      event.name,
      for (final String name in event.parameters.keys)
        if (!PrivateData.isPrivate(name)) name,
    ];
    for (final String name in names) {
      if (!_validName.hasMatch(name)) {
        return 'has the name "$name", which must be 1 to 40 small letters, '
            'digits and "_", starting with a letter';
      }
      if (_reserved.hasMatch(name)) return 'uses the reserved name "$name"';
    }
    if (event.parameters.length > _maxParameters) {
      return 'has more than $_maxParameters values';
    }
    for (final MapEntry<String, Object> e in event.parameters.entries) {
      final Object value = e.value;
      if (value is! String && !(value is num && value.isFinite)) {
        return 'has a value "${e.key}" that is neither text nor a number';
      }
    }
    return null;
  }

  static String _cut(String text) {
    if (text.length <= _maxText) return text;
    final bool splitsCharacter =
        (text.codeUnitAt(_maxText - 1) & 0xFC00) == 0xD800;
    return text.substring(0, splitsCharacter ? _maxText - 1 : _maxText);
  }
}
