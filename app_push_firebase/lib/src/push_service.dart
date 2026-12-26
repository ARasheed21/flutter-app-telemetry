import 'push_messages.dart';

/// A message and the id that Firebase gave it.
typedef ServiceMessage = ({String? id, PushMessage message});

/// What Firebase offers, as it is. `KitPushMessages` adds the rules.
abstract interface class PushService {
  /// The decision of the customer.
  Future<PushPermission> permission();

  /// Asks the customer.
  Future<PushPermission> askPermission();

  /// Asks for an address, which arrives in [addresses].
  Future<void> register();

  /// Gives the address back.
  Future<void> unregister();

  /// New addresses.
  Stream<String> get addresses;

  /// Messages while the app is open.
  Stream<ServiceMessage> get arrivedMessages;

  /// Taps while the app runs.
  Stream<ServiceMessage> get openedMessages;

  /// The tap that started the app.
  Future<ServiceMessage?> openedAtStart();
}
