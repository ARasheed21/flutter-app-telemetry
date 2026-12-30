import 'package:app_remote_settings_firebase/app_remote_settings_firebase.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  const FlagSetting flag = FlagSetting('flag', builtIn: true);
  const NumberSetting number = NumberSetting(
    'number',
    builtIn: 0,
    min: 0,
    max: 10,
  );
  const TextSetting text = TextSetting('text', builtIn: 'x', maxLength: 3);

  test('a flag is only true or false', () {
    expect(flag.parse('true'), isTrue);
    expect(flag.parse(' False\n'), isFalse);
    for (final String wrong in <String>['ture', '', '0', '1', 'off']) {
      expect(flag.parse(wrong), isNull, reason: wrong);
    }
  });

  test('a number is whole and within its limits', () {
    expect(number.parse('0'), 0);
    expect(number.parse(' 10 '), 10);
    for (final String wrong in <String>['-1', '11', '1.5', '', 'x', '0x5']) {
      expect(number.parse(wrong), isNull, reason: wrong);
    }
    expect(const NumberSetting('n', builtIn: 0).parse('-99'), -99);
  });

  test('a text may be empty, but not too long', () {
    expect(text.parse(''), '');
    expect(text.parse('abc'), 'abc');
    expect(text.parse('abcd'), isNull);
  });

  group('fixed settings', () {
    test('have the built-in value until another one is set', () async {
      final FixedRemoteSettings settings = FixedRemoteSettings();
      int changes = 0;
      settings.changes.listen((_) => changes++);
      expect(settings.read(flag), isTrue);
      settings
        ..set(flag, false)
        ..set(number, 7)
        ..set(text, '');
      await pumpEventQueue();
      expect(settings.read(flag), isFalse);
      expect(settings.read(number), 7);
      expect(settings.read(text), '');
      expect(changes, 3);
    });

    test('refuse what Firebase could not send either', () {
      final FixedRemoteSettings settings = FixedRemoteSettings();
      expect(() => settings.set(number, 11), throwsArgumentError);
      expect(() => settings.set<Object>(flag, 'false'), throwsArgumentError);
      expect(settings.read(flag), isTrue);
    });
  });
}
