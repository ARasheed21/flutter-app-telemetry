import 'package:app_push_firebase/app_push_firebase.dart';
import 'package:app_push_firebase/src/firebase_service.dart';
import 'package:firebase_messaging/firebase_messaging.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  test('takes the title, text and data of a message', () {
    final (:String? id, :PushMessage message) = messageOf(
      const RemoteMessage(
        messageId: '7',
        notification: RemoteNotification(title: 'Title', body: 'Text'),
        data: <String, dynamic>{'order': 'a', 'count': 2},
      ),
    );
    expect(id, '7');
    expect(message.title, 'Title');
    expect(message.text, 'Text');
    expect(message.data, {'order': 'a', 'count': '2'});
  });

  test('a message with data only has no title', () {
    expect(messageOf(const RemoteMessage()).message.title, isNull);
  });

  for (final (AuthorizationStatus status, PushPermission expected)
      in <(AuthorizationStatus, PushPermission)>[
        (AuthorizationStatus.authorized, PushPermission.allowed),
        (AuthorizationStatus.provisional, PushPermission.allowed),
        (AuthorizationStatus.notDetermined, PushPermission.notAsked),
        (AuthorizationStatus.denied, PushPermission.refused),
        (AuthorizationStatus.deniedPermanently, PushPermission.blocked),
      ]) {
    test('$status means $expected', () {
      expect(
        permissionOf(
          NotificationSettings(
            alert: AppleNotificationSetting.notSupported,
            announcement: AppleNotificationSetting.notSupported,
            authorizationStatus: status,
            badge: AppleNotificationSetting.notSupported,
            carPlay: AppleNotificationSetting.notSupported,
            lockScreen: AppleNotificationSetting.notSupported,
            notificationCenter: AppleNotificationSetting.notSupported,
            showPreviews: AppleShowPreviewSetting.notSupported,
            timeSensitive: AppleNotificationSetting.notSupported,
            criticalAlert: AppleNotificationSetting.notSupported,
            sound: AppleNotificationSetting.notSupported,
            providesAppNotificationSettings:
                AppleNotificationSetting.notSupported,
          ),
        ),
        expected,
      );
    });
  }
}
