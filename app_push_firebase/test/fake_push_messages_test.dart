import 'package:app_push_firebase/app_push_firebase.dart';
import 'package:app_push_firebase/testing.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  test('behaves like the real one', () async {
    final FakePushMessages push = FakePushMessages();
    final List<String> addresses = <String>[];
    push.addresses.listen(addresses.add);
    push.changeAddress('a');
    await pumpEventQueue();
    expect(addresses, isEmpty);

    expect(await push.askPermission(), PushPermission.allowed);
    expect(push.questions, 1);
    expect(await push.register(), isTrue);
    push.changeAddress('b');
    await pumpEventQueue();
    expect(addresses, ['a', 'b']);

    push.online = false;
    expect(await push.unregister(), isFalse);
    expect(push.registered, isTrue);
    push.online = true;
    expect(await push.unregister(), isTrue);
    expect(push.registered, isFalse);
  });

  test('the tap that started the app waits for a listener', () async {
    final FakePushMessages push =
        FakePushMessages()..tap(const PushMessage(title: 'x'));
    expect((await push.opened.first).title, 'x');
  });
}
