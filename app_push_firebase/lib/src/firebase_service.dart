import 'package:firebase_messaging/firebase_messaging.dart';

import 'push_messages.dart';
import 'push_service.dart';

/// Firebase Cloud Messaging. Firebase must be running.
final class FirebasePushService implements PushService {
  final FirebaseMessaging _messaging = FirebaseMessaging.instance;

  @override
  Future<PushPermission> permission() async =>
      permissionOf(await _messaging.getNotificationSettings());

  @override
  Future<PushPermission> askPermission() async =>
      permissionOf(await _messaging.requestPermission());

  @override
  Future<void> register() => _messaging.register();

  @override
  Future<void> unregister() => _messaging.unregister();

  @override
  Stream<String> get addresses => _messaging.onRegistered;

  @override
  Stream<ServiceMessage> get arrivedMessages =>
      FirebaseMessaging.onMessage.map(messageOf);

  @override
  Stream<ServiceMessage> get openedMessages =>
      FirebaseMessaging.onMessageOpenedApp.map(messageOf);

  @override
  Future<ServiceMessage?> openedAtStart() async {
    final RemoteMessage? message = await _messaging.getInitialMessage();
    return message == null ? null : messageOf(message);
  }
}

/// What Firebase's [settings] mean for the project.
PushPermission permissionOf(NotificationSettings settings) => switch (settings
    .authorizationStatus) {
  AuthorizationStatus.authorized ||
  AuthorizationStatus.provisional => PushPermission.allowed,
  AuthorizationStatus.notDetermined => PushPermission.notAsked,
  AuthorizationStatus.denied => PushPermission.refused,
  AuthorizationStatus.deniedPermanently => PushPermission.blocked,
};

/// The parts of a Firebase [message] that a project uses.
ServiceMessage messageOf(RemoteMessage message) => (
  id: message.messageId,
  message: PushMessage(
    title: message.notification?.title,
    text: message.notification?.body,
    data: <String, String>{
      for (final MapEntry<String, dynamic> entry in message.data.entries)
        entry.key: '${entry.value}',
    },
  ),
);
