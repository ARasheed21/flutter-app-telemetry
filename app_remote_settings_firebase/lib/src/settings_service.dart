/// What Firebase offers, as it is. `KitRemoteSettings` adds the rules.
abstract interface class SettingsService {
  /// Uses the values that were loaded last, and returns whether they are new.
  /// Needs no connection.
  Future<bool> activate();

  /// Loads the values, unless that happened a short time ago.
  Future<void> fetch();

  /// The text in use for [name], or `null` when Firebase has none.
  String? value(String name);

  /// Tells that new values were loaded because somebody published them. They
  /// are not in use before [activate].
  Stream<void> get updates;
}
