import 'push_messages.dart';

/// For a phone or a build without Firebase, and for projects that switch push
/// messages off.
final class NoPushMessages implements PushMessages {
  /// Never receives anything.
  const NoPushMessages();

  @override
  Future<PushPermission> permission() async => PushPermission.unavailable;

  @override
  Future<PushPermission> askPermission() async => PushPermission.unavailable;

  @override
  Future<bool> register() async => false;

  @override
  Future<bool> unregister() async => false;

  @override
  Stream<String> get addresses => const Stream<String>.empty();

  @override
  Stream<PushMessage> get arrived => const Stream<PushMessage>.empty();

  @override
  Stream<PushMessage> get opened => const Stream<PushMessage>.empty();
}
