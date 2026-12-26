import 'dart:async';

import 'package:firebase_core/firebase_core.dart';
import 'package:flutter/foundation.dart';

import 'firebase_service.dart';
import 'kit_push_messages.dart';
import 'no_push_messages.dart';
import 'push_messages.dart';
import 'push_service.dart';

/// Hears what went wrong. The app needs to do nothing about it.
typedef PushErrorHandler = void Function(Object error, StackTrace stackTrace);

/// Starts Firebase, unless it runs already, and listens for messages. Call it
/// once in `main()`, after `WidgetsFlutterBinding.ensureInitialized()`.
///
/// It never throws. Without a `google-services.json`, or when Firebase does not
/// start within three seconds, the result does nothing for this run of the app
/// and its permission is [PushPermission.unavailable].
///
/// Nothing is registered with Google before [PushMessages.register].
///
/// [onError] hears problems, such as a missing connection; without it they are
/// printed during development. [options] are needed only without a
/// `google-services.json`.
Future<PushMessages> startFirebasePush({
  PushErrorHandler? onError,
  FirebaseOptions? options,
}) => startPush(
  connect: () async {
    if (Firebase.apps.isEmpty) await Firebase.initializeApp(options: options);
    return FirebasePushService();
  },
  onError: onError ?? _print,
);

/// [startFirebasePush] with any service, for tests.
Future<PushMessages> startPush({
  required Future<PushService> Function() connect,
  required PushErrorHandler onError,
  Duration patience = const Duration(seconds: 3),
}) async {
  try {
    return KitPushMessages(await connect().timeout(patience), onError: onError);
  } on Object catch (error, stackTrace) {
    onError(error, stackTrace);
    return const NoPushMessages();
  }
}

void _print(Object error, StackTrace stackTrace) {
  if (kDebugMode) debugPrint('Push messages: $error');
}
