import 'dart:async';

import 'remote_settings.dart';
import 'setting.dart';
import 'settings_service.dart';
import 'start.dart';

/// The rules of the kit on top of a [SettingsService].
final class KitRemoteSettings implements RemoteSettings {
  /// All settings have their built-in values until [join].
  KitRemoteSettings({required SettingsErrorHandler onError})
    : _onError = onError;

  SettingsService? _service;
  final SettingsErrorHandler _onError;
  final StreamController<void> _changes = StreamController<void>.broadcast();

  /// The wrong text of each setting that was reported. Pages read often.
  final Map<String, String> _reported = <String, String>{};

  @override
  Stream<void> get changes => _changes.stream;

  /// Uses the values of [service], and loads new ones in the background from
  /// now on.
  void join(SettingsService service) {
    _service = service;
    _changes.add(null);
    unawaited(_load(service));
  }

  @override
  T read<T extends Object>(Setting<T> setting) {
    try {
      final String? text = _service?.value(setting.name);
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

  Future<void> _load(SettingsService service) async {
    await _try(service.fetch);
    await _use(service);
    // Afterwards, because Firebase would load the same values twice.
    try {
      service.updates.listen(
        (_) => unawaited(_use(service)),
        onError: _onError,
      );
    } on Object catch (error, stackTrace) {
      _onError(error, stackTrace);
    }
  }

  Future<void> _use(SettingsService service) => _try(() async {
    if (await service.activate()) _changes.add(null);
  });

  Future<void> _try(Future<void> Function() action) async {
    try {
      await action();
    } on Object catch (error, stackTrace) {
      _onError(error, stackTrace);
    }
  }
}
