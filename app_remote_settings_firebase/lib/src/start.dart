import 'dart:async';

import 'package:firebase_core/firebase_core.dart';
import 'package:flutter/foundation.dart';

import 'firebase_service.dart';
import 'fixed_remote_settings.dart';
import 'kit_remote_settings.dart';
import 'remote_settings.dart';
import 'settings_service.dart';

/// Hears what went wrong, such as a missing connection or a
/// `WrongSettingValue`. The app needs to do nothing about it.
typedef SettingsErrorHandler =
    void Function(Object error, StackTrace stackTrace);

/// Starts Firebase, unless it runs already, and uses the values that this phone
/// loaded last. New ones are loaded in the background. Call it once in
/// `main()`, after `WidgetsFlutterBinding.ensureInitialized()`.
///
/// It never throws. Without a `google-services.json`, or when Firebase does not
/// start within three seconds, all settings have their built-in values for this
/// run of the app.
///
/// Without [onError] problems are printed during development. [options] are
/// needed only without a `google-services.json`.
Future<RemoteSettings> startFirebaseRemoteSettings({
  SettingsErrorHandler? onError,
  FirebaseOptions? options,
}) => startRemoteSettings(
  connect: () async {
    if (Firebase.apps.isEmpty) await Firebase.initializeApp(options: options);
    return FirebaseSettingsService();
  },
  onError: onError ?? _print,
);

/// [startFirebaseRemoteSettings] with any service, for tests.
Future<RemoteSettings> startRemoteSettings({
  required Future<SettingsService> Function() connect,
  required SettingsErrorHandler onError,
  Duration patience = const Duration(seconds: 3),
}) async {
  Future<SettingsService> ready() async {
    final SettingsService service = await connect();
    await service.activate();
    return service;
  }

  try {
    return KitRemoteSettings(await ready().timeout(patience), onError: onError);
  } on Object catch (error, stackTrace) {
    onError(error, stackTrace);
    return FixedRemoteSettings();
  }
}

void _print(Object error, StackTrace stackTrace) {
  if (kDebugMode) debugPrint('Remote settings: $error');
}
