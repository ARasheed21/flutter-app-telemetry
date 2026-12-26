/// Push messages on this phone. Nothing here ever throws.
abstract interface class PushMessages {
  /// Whether the customer allows messages.
  Future<PushPermission> permission();

  /// Shows the question of the phone, if it still allows it, and returns the
  /// answer.
  Future<PushPermission> askPermission();

  /// Starts receiving, and returns whether that worked. The address arrives in
  /// [addresses]. Call it at every start of the app for which messages are
  /// wanted, also because it can fail without a connection.
  Future<bool> register();

  /// This phone gets no more messages until [register] is called again. Returns
  /// whether that worked; without a connection it does not.
  Future<bool> unregister();

  /// Where the backend sends to: the Firebase installation id. A new value
  /// replaces the old one. A new listener first hears the current one.
  Stream<String> get addresses;

  /// Messages that arrive while the app is open. Android shows nothing then.
  Stream<PushMessage> get arrived;

  /// Messages that the customer tapped, including the one that started the app.
  /// They wait until somebody listens.
  Stream<PushMessage> get opened;
}

/// What the customer has decided about messages.
enum PushPermission {
  /// Messages are shown.
  allowed,

  /// The customer has not been asked yet.
  notAsked,

  /// The customer said no, and may be asked once more.
  refused,

  /// The phone does not show the question again. Only its settings help.
  blocked,

  /// This phone or this build cannot receive messages.
  unavailable,
}

/// One message.
final class PushMessage {
  /// A message with what the backend sent.
  const PushMessage({
    this.title,
    this.text,
    this.data = const <String, String>{},
  });

  /// The first line of the notification.
  final String? title;

  /// The text below it.
  final String? text;

  /// What the backend added for the app. It comes from outside: check it.
  final Map<String, String> data;
}
