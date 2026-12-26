/// Something a customer did. Each project writes its own as small classes:
///
/// ```dart
/// final class ProductViewed extends AnalyticsEvent {
///   ProductViewed(String id) : super('view_item', {'item_id': id});
/// }
/// ```
abstract class AnalyticsEvent {
  /// An event with a [name] such as `view_item` and its values.
  const AnalyticsEvent(this.name, [this.parameters = const <String, Object>{}]);

  /// Up to 40 small letters, digits and `_`, starting with a letter.
  final String name;

  /// Up to 25 values, each a [String] or a finite [num]. Their names follow the
  /// same rules as [name].
  final Map<String, Object> parameters;

  @override
  String toString() => parameters.isEmpty ? name : '$name $parameters';
}

/// What customers do in the app.
abstract interface class Analytics {
  /// Counts [event].
  void track(AnalyticsEvent event);

  /// Says which screen is open now. Pass the pattern, such as `/orders/:id`,
  /// and never an address with a real id. The same one again is ignored.
  void screen(String name);
}

/// Counts nothing.
final class NoAnalytics implements Analytics {
  /// The default where nobody passed another one.
  const NoAnalytics();

  @override
  void track(AnalyticsEvent event) {}

  @override
  void screen(String name) {}
}
