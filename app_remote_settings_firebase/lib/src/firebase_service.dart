import 'package:firebase_remote_config/firebase_remote_config.dart';

import 'settings_service.dart';

/// Firebase Remote Config with its own limits: it loads at most once in 12
/// hours, except for published changes. Firebase must be running.
final class FirebaseSettingsService implements SettingsService {
  final FirebaseRemoteConfig _config = FirebaseRemoteConfig.instance;

  @override
  Future<bool> activate() => _config.activate();

  @override
  Future<void> fetch() => _config.fetch();

  @override
  String? value(String name) => textOf(_config.getValue(name));

  @override
  Stream<void> get updates => _config.onConfigUpdated;
}

/// The text of a [value] that comes from Firebase. An empty one is a value too.
String? textOf(RemoteConfigValue value) =>
    value.source == ValueSource.valueRemote ? value.asString() : null;
