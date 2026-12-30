import 'dart:convert';

import 'package:app_remote_settings_firebase/src/firebase_service.dart';
import 'package:firebase_remote_config/firebase_remote_config.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  test('only what somebody entered in Firebase is a value', () {
    // ignore: invalid_use_of_protected_member
    RemoteConfigValue value(String? text, ValueSource source) =>
    // ignore: invalid_use_of_protected_member
    RemoteConfigValue(text == null ? null : utf8.encode(text), source);
    expect(textOf(value('ü', ValueSource.valueRemote)), 'ü');
    expect(textOf(value('', ValueSource.valueRemote)), '');
    expect(textOf(value(null, ValueSource.valueStatic)), isNull);
    expect(textOf(value('x', ValueSource.valueDefault)), isNull);
  });
}
