import 'dart:async';

import 'package:app_telemetry/app_telemetry.dart';
import 'package:test/test.dart';

final class _SaveException implements Exception {
  @override
  String toString() => 'failed for 12 Nile Street';
}

List<String> _printed(void Function() run) {
  final List<String> lines = <String>[];
  runZoned(
    run,
    zoneSpecification: ZoneSpecification(
      print: (_, _, _, String line) => lines.add(line),
    ),
  );
  return lines;
}

void main() {
  void use(Reporter reporter) =>
      reporter
        ..log(AppLogLevel.debug, 'http')
        ..log(AppLogLevel.info, 'login', context: {'email': 'a@b.co', 'try': 1})
        ..recordError(_SaveException(), context: {'phone': '0100'});

  test('shows everything while developing', () {
    final String all = _printed(() => use(const ConsoleReporter())).join();
    expect(all, allOf(contains('http'), contains('a@b.co'), contains('Nile')));
  });

  test('shows no private data and no details in a release', () {
    final List<String> lines = _printed(
      () => use(const ConsoleReporter.release()),
    );
    expect(lines.first, '[info] login {try: 1}');
    expect(lines.last, startsWith('[error] _SaveException'));
    expect(lines.join(), isNot(anyOf(contains('0100'), contains('http'))));
  });
}
