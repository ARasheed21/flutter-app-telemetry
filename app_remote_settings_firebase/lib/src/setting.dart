/// One setting of a project. The [builtIn] value counts until Firebase has
/// another one that fits.
///
/// Anyone who has the app can read every value, so a setting is never a secret.
sealed class Setting<T extends Object> {
  /// [name] is the name of the parameter in the Firebase console.
  const Setting(this.name, {required this.builtIn});

  /// The name of the parameter in the Firebase console.
  final String name;

  /// The value without Firebase.
  final T builtIn;

  /// What [text] from Firebase means, or `null` when it does not fit.
  T? parse(String text);

  /// Whether this setting can have [value].
  bool accepts(Object value) => value is T && parse('$value') == value;
}

/// On or off.
final class FlagSetting extends Setting<bool> {
  /// A switch.
  const FlagSetting(super.name, {required super.builtIn});

  /// Only `true` and `false`. Firebase itself reads every other text as off, so
  /// that a typing mistake would switch something off.
  @override
  bool? parse(String text) => bool.tryParse(text.trim(), caseSensitive: false);
}

/// A whole number.
final class NumberSetting extends Setting<int> {
  /// A number from [min] to [max], both included.
  const NumberSetting(super.name, {required super.builtIn, this.min, this.max});

  /// The smallest number that fits.
  final int? min;

  /// The largest number that fits.
  final int? max;

  @override
  int? parse(String text) {
    final int? number = int.tryParse(text.trim(), radix: 10);
    if (number == null) return null;
    if (min case final int min when number < min) return null;
    if (max case final int max when number > max) return null;
    return number;
  }
}

/// A text. It may be empty.
final class TextSetting extends Setting<String> {
  /// A text of up to [maxLength] characters.
  const TextSetting(
    super.name, {
    required super.builtIn,
    required this.maxLength,
  });

  /// A longer text does not fit, and is not cut.
  final int maxLength;

  @override
  String? parse(String text) => text.length <= maxLength ? text : null;
}
