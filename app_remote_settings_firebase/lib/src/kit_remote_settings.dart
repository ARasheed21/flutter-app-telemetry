import 'dart:async';

import 'remote_settings.dart';
import 'setting.dart';
import 'settings_service.dart';
import 'start.dart';

/// The rules of the kit on top of a [SettingsService].
final class KitRemoteSettings implements RemoteSettings {
  /// Loads new values in the background from now on.
  KitRemoteSettings(this._service, {required SettingsErrorHandler onError})
    : _onError = onError {
    unawaited(_load());
  }

  final SettingsService _service;
  final SettingsErrorHandler _onError;
  final StreamController<void> _changes = StreamController<void>.broadcast();

  /// The wrong text of each setting that was reported. Pages read often.
  final Map<String, String> _reported = <String, String>{};

  @override
  Stream<void> get changes => _changes.stream;

  @override
  T read<T extends Object>(Setting<T> setting) {
    try {
      final String? text = _service.value(setting.name);
      if (text == null) return setting.builtIn;
      final T? value = setting.parse(text);
      if (value != null) return value;
      if (_reported[setting.name] != text) {
        _reported[setting.name] = text;
        _onError(WrongSettingValue(setting.name), StackTrace.current);
      }
    } on Object catch (error, stackTrace) {
      _onError(error, stackTrace);
    }
    return setting.builtIn;
  }

  Future<void> _load() async {
    await _try(_service.fetch);
    await _use();
    // Afterwards, because Firebase would load the same values twice.
    try {
      _service.updates.listen((_) => unawaited(_use()), onError: _onError);
    } on Object catch (error, stackTrace) {
      _onError(error, stackTrace);
    }
  }

  Future<void> _use() => _try(() async {
    if (await _service.activate()) _changes.add(null);
  });

  Future<void> _try(Future<void> Function() action) async {
    try {
      await action();
    } on Object catch (error, stackTrace) {
      _onError(error, stackTrace);
    }
  }
}
