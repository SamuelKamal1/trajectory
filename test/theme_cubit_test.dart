import 'package:material_ui/material_ui.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:trajectory/core/locale/locale_cubit.dart';
import 'package:trajectory/core/theme/app_theme.dart';
import 'package:trajectory/core/theme/theme_cubit.dart';
import 'package:trajectory/features/Settings/presentation/views/widgets/settings_list.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  test('theme mode persists across cubit instances', () async {
    SharedPreferences.setMockInitialValues({});
    final first = ThemeCubit();
    await first.setMode(ThemeMode.dark);

    final second = ThemeCubit();
    await second.load();
    expect(second.state, ThemeMode.dark);
  });

  test('theme mode defaults to system', () async {
    SharedPreferences.setMockInitialValues({});
    final cubit = ThemeCubit();
    await cubit.load();
    expect(cubit.state, ThemeMode.system);
  });

  testWidgets('settings exposes a theme picker that switches mode', (
    tester,
  ) async {
    SharedPreferences.setMockInitialValues({});
    final cubit = ThemeCubit();
    await tester.pumpWidget(
      MultiBlocProvider(
        providers: [
          BlocProvider<ThemeCubit>.value(value: cubit),
          BlocProvider<LocaleCubit>(create: (_) => LocaleCubit()),
        ],
        child: const MaterialApp(home: Scaffold(body: SettingsList())),
      ),
    );
    await tester.pumpAndSettle();

    expect(find.text('Theme'), findsOneWidget);
    // Both the Theme and Language rows show "System default" initially.
    expect(find.text('System default'), findsNWidgets(2));

    await tester.tap(find.text('System default').first);
    await tester.pumpAndSettle();
    await tester.tap(find.text('Dark').last);
    await tester.pumpAndSettle();

    expect(cubit.state, ThemeMode.dark);
    expect(find.text('Dark'), findsOneWidget);
  });

  testWidgets('dark theme paints a dark scaffold without overflow', (
    tester,
  ) async {
    SharedPreferences.setMockInitialValues({});
    await tester.pumpWidget(
      MaterialApp(
        theme: AppTheme.light(),
        darkTheme: AppTheme.dark(),
        themeMode: ThemeMode.dark,
        home: Builder(
          builder: (context) {
            expect(Theme.of(context).brightness, Brightness.dark);
            return const Scaffold(body: Text('hello'));
          },
        ),
      ),
    );
    final scaffold = tester.widget<Scaffold>(find.byType(Scaffold));
    expect(scaffold.backgroundColor, isNull); // comes from the theme
    final context = tester.element(find.text('hello'));
    expect(Theme.of(context).scaffoldBackgroundColor, const Color(0xFF121212));
    expect(tester.takeException(), isNull);
  });

  testWidgets('light theme keeps the original palette', (tester) async {
    final theme = AppTheme.light();
    expect(theme.colorScheme.primary, const Color.fromARGB(255, 0, 225, 210));
    expect(theme.scaffoldBackgroundColor, Colors.white);
    expect(theme.colorScheme.onSurface, Colors.grey.shade800);
  });
}
