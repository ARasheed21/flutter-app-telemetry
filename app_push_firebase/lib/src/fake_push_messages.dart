import 'dart:async';

import 'held_streams.dart';
import 'push_messages.dart';

/// A phone for tests. It behaves like the real one, and the test decides what
/// the customer and Google do.
final class FakePushMessages implements PushMessages {
  /// Starts with this permission; [answer] is what the customer will say.
  FakePushMessages({
    this.currentPermission = PushPermission.notAsked,
    this.answer = PushPermission.allowed,
    this.address = 'address',
  });

  /// What [permission] returns.
  PushPermission currentPermission;

  /// What the customer says when asked.
  PushPermission answer;

  /// The address that [register] brings.
  String address;

  /// Whether Google can be reached.
  bool online = true;

  /// How often the customer was asked.
  int questions = 0;

  /// Whether this phone gets messages.
  bool registered = false;

  final LatestValue<String> _addresses = LatestValue<String>();
  final StreamController<PushMessage> _arrived =
      StreamController<PushMessage>.broadcast();
  final WaitingEvents<PushMessage> _opened = WaitingEvents<PushMessage>();

  /// A message arrives while the app is open.
  void arrive(PushMessage message) => _arrived.add(message);

  /// The customer taps a message. Before the app listens, this is the tap that
  /// started it.
  void tap(PushMessage message) => _opened.add(message);

  /// Google gives the phone a new address.
  void changeAddress(String newAddress) {
    address = newAddress;
    if (registered) _addresses.add(newAddress);
  }

  @override
  Future<PushPermission> permission() async => currentPermission;

  @override
  Future<PushPermission> askPermission() async {
    questions++;
    return currentPermission = answer;
  }

  @override
  Future<bool> register() async {
    if (!online) return false;
    registered = true;
    _addresses.add(address);
    return true;
  }

  @override
  Future<bool> unregister() async {
    _addresses.clear();
    if (!online) return false;
    registered = false;
    return true;
  }

  @override
  Stream<String> get addresses => _addresses.stream;

  @override
  Stream<PushMessage> get arrived => _arrived.stream;

  @override
  Stream<PushMessage> get opened => _opened.stream;
}
