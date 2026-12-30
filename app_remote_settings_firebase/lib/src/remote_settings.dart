import 'setting.dart';

/// The settings as they are now. Nothing here ever throws.
abstract interface class RemoteSettings {
  /// The current value, at once. It is the built-in one when Firebase has none
  /// or has one that does not fit.
  T read<T extends Object>(Setting<T> setting);

  /// Tells that some values may have changed while the app runs. Read again
  /// those that are on screen.
  Stream<void> get changes;
}

/// Firebase has a value that does not fit its setting.
final class WrongSettingValue implements Exception {
  /// The value of the setting [name] does not fit.
  const WrongSettingValue(this.name);

  /// The name of the parameter in the Firebase console.
  final String name;

  @override
  String toString() => 'The value of "$name" in Firebase does not fit';
}
