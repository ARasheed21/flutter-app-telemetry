import 'package:app_telemetry/app_telemetry.dart';
import 'package:flutter/foundation.dart';

/// Tells [Analytics] which screen is open, with any router.
///
/// With go_router, whose pages behind tabs a `NavigatorObserver` does not see:
///
/// ```dart
/// ScreenTracker(
///   changes: router.routerDelegate,
///   current: () => router.routerDelegate.currentConfiguration.fullPath,
///   analytics: telemetry,
/// );
/// ```
final class ScreenTracker {
  /// Reports [current] now and after each of the [changes]. It has to return the
  /// pattern of the route, never an address with a real id. Nothing is reported
  /// for `null` or an empty text.
  ScreenTracker({
    required Listenable changes,
    required String? Function() current,
    required Analytics analytics,
  }) : _changes = changes,
       _current = current,
       _analytics = analytics {
    _changes.addListener(_report);
    _report();
  }

  final Listenable _changes;
  final String? Function() _current;
  final Analytics _analytics;

  void _report() {
    final String? screen = _current();
    if (screen != null && screen.isNotEmpty) _analytics.screen(screen);
  }

  /// Stops reporting.
  void dispose() => _changes.removeListener(_report);
}
