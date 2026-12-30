import 'dart:async';

import 'package:firebase_core/firebase_core.dart';
import 'package:flutter/foundation.dart';

import 'firebase_service.dart';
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
/// It never throws. Without a `google-services.json` all settings have their
/// built-in values. When Firebase needs more than three seconds, they have them
/// until it is ready, which `changes` tells.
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
  final KitRemoteSettings settings = KitRemoteSettings(onError: onError);
  Future<void> join() async {
    try {
      final SettingsService service = await connect();
      await service.activate();
      settings.join(service);
    } on Object catch (error, stackTrace) {
      onError(error, stackTrace);
    }
  }

  try {
    await join().timeout(patience);
  } on TimeoutException catch (error, stackTrace) {
    onError(error, stackTrace); // It may still join later.
  }
  return settings;
}

void _print(Object error, StackTrace stackTrace) {
  if (kDebugMode) debugPrint('Remote settings: $error');
}
