/// Settings that can be changed in Firebase Remote Config without a new release
/// of the app. Start with [startFirebaseRemoteSettings].
library;

export 'src/fixed_remote_settings.dart';
export 'src/remote_settings.dart';
export 'src/setting.dart';
export 'src/start.dart' show SettingsErrorHandler, startFirebaseRemoteSettings;
