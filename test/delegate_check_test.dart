import 'package:flutter/widgets.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:trajectory/core/locale/localization_delegates.dart';

void main() {
  test('which delegates support ar', () {
    for (final d in appLocalizationsDelegates) {
      // ignore: avoid_print
      print('DELEGATE ${d.type} -> ar supported: ${d.isSupported(const Locale('ar'))}');
    }
  });
}
