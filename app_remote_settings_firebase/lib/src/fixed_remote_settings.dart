import 'dart:async';

import 'remote_settings.dart';
import 'setting.dart';

/// Settings without Firebase, for tests, for development, and for a phone on
/// which Firebase does not start. Each has its built-in value until [set].
final class FixedRemoteSettings implements RemoteSettings {
  final Map<String, Object> _values = <String, Object>{};
  final StreamController<void> _changes = StreamController<void>.broadcast();

  /// Gives [setting] another value, as if it came from Firebase.
  void set<T extends Object>(Setting<T> setting, T value) {
    if (!setting.accepts(value)) {
      throw ArgumentError.value(value, setting.name, 'does not fit');
    }
    _values[setting.name] = value;
    _changes.add(null);
  }

  @override
  T read<T extends Object>(Setting<T> setting) => switch (_values[setting
      .name]) {
    final T value => value,
    _ => setting.builtIn,
  };

  @override
  Stream<void> get changes => _changes.stream;
}
