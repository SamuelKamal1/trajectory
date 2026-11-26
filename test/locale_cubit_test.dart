import 'dart:ui' show Locale;

import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:trajectory/core/locale/locale_cubit.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  test('locale defaults to system (null) and persists a choice', () async {
    SharedPreferences.setMockInitialValues({});
    final first = LocaleCubit();
    await first.load();
    expect(first.state, isNull);

    await first.setLocale(const Locale('ar'));
    final second = LocaleCubit();
    await second.load();
    expect(second.state, const Locale('ar'));

    await second.setLocale(null);
    final third = LocaleCubit();
    await third.load();
    expect(third.state, isNull);
  });
}
