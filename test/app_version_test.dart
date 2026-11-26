import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:trajectory/core/app_version.dart';

void main() {
  test('app version constants match pubspec.yaml', () {
    final pubspec = File('pubspec.yaml').readAsStringSync();
    final match = RegExp(
      r'^version:\s*(\S+)\s*$',
      multiLine: true,
    ).firstMatch(pubspec);
    expect(match, isNotNull);
    expect(match!.group(1), '$appVersionName+$appBuildNumber');
  });
}
