import 'dart:async';
import 'dart:io';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_localizations/flutter_localizations.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:go_router/go_router.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:trajectory/core/navigation/shell_scaffold.dart';
import 'package:trajectory/core/notifications/reminder_permission_setup.dart';
import 'package:trajectory/core/theme/app_theme.dart';
import 'package:trajectory/features/OnBoarding/presentation/manager/onboarding_prefs.dart';
import 'package:trajectory/features/OnBoarding/presentation/views/onboarding_view.dart';
import 'package:trajectory/l10n/app_localizations.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();
  setUpAll(() async {
    SharedPreferences.setMockInitialValues({});
    await OnboardingPrefs.init();
    for (final entry in {
      'Roboto': 'Roboto.ttf',
      'Ahem': 'Roboto.ttf',
      'NotoSansArabic': 'NotoSansArabic.ttf',
    }.entries) {
      final bytes = await File('test/fonts/${entry.value}').readAsBytes();
      await (FontLoader(
        entry.key,
      )..addFont(Future.value(ByteData.sublistView(bytes)))).load();
    }
    final latin = await File('test/fonts/Roboto.ttf').readAsBytes();
    await (FontLoader(
      'NotoSansArabic',
    )..addFont(Future.value(ByteData.sublistView(latin)))).load();
    final iconBytes = await File(
      '/downloads/toolchain/flutter/bin/cache/artifacts/material_fonts/MaterialIcons-Regular.otf',
    ).readAsBytes();
    await (FontLoader(
      'MaterialIcons',
    )..addFont(Future.value(ByteData.sublistView(iconBytes)))).load();
  });
  for (final language in ['ar', 'en']) {
    for (final dark in [false, true]) {
      testWidgets(
        'onboarding precedes permission and requests once $language $dark',
        (tester) async {
          final p = await SharedPreferences.getInstance();
          await p.clear();
          // OnboardingPrefs keeps its process-local preferences handle. Keep it
          // in sync when several simulated installs run in this test process.
          await p.setBool('onboardingSeen', false);
          int needs = 0;
          int requests = 0;
          final request = Completer<void>();
          final setup = ReminderPermissionSetup(
            preferences: () async => p,
            needs: () async {
              needs++;
              return (notifications: true, exact: false, overlay: false);
            },
            requestNotifications: () async {
              requests++;
              await request.future;
            },
            requestExact: () async {
              fail('not needed');
            },
            requestOverlay: () async {},
            sync: () async {},
          );
          final router = GoRouter(
            initialLocation: '/onboarding',
            routes: [
              GoRoute(
                path: '/onboarding',
                builder: (_, _) => const OnBoardingView(),
              ),
              StatefulShellRoute.indexedStack(
                builder: (_, _, shell) => ShellScaffold(
                  navigationShell: shell,
                  permissionSetup: setup,
                ),
                branches: [
                  StatefulShellBranch(
                    routes: [
                      GoRoute(
                        path: '/home',
                        builder: (_, _) =>
                            const Center(child: Text('Main app')),
                      ),
                    ],
                  ),
                ],
              ),
            ],
          );
          tester.view.physicalSize = const Size(390, 844);
          tester.view.devicePixelRatio = 1;
          addTearDown(tester.view.reset);
          final base = dark ? AppTheme.dark() : AppTheme.light();
          await tester.pumpWidget(
            MaterialApp.router(
              debugShowCheckedModeBanner: false,
              routerConfig: router,
              locale: Locale(language),
              supportedLocales: const [Locale('ar'), Locale('en')],
              localizationsDelegates: const [
                AppLocalizations.delegate,
                GlobalMaterialLocalizations.delegate,
                GlobalWidgetsLocalizations.delegate,
                GlobalCupertinoLocalizations.delegate,
              ],
              theme: base.copyWith(
                textTheme: base.textTheme.apply(
                  fontFamily: language == 'ar' ? 'NotoSansArabic' : 'Roboto',
                  fontFamilyFallback: const ['NotoSansArabic', 'Roboto'],
                ),
              ),
            ),
          );
          await tester.runAsync(() async {
            await Future<void>.delayed(const Duration(milliseconds: 120));
            await tester.pump(const Duration(seconds: 1));
          });
          final tag = '${language}_${dark ? 'dark' : 'light'}';
          Future<void> capture(String stage) async {
            if (const bool.fromEnvironment('SCREENSHOTS')) {
              await expectLater(
                find.byType(MaterialApp),
                matchesGoldenFile('goldens/ui111_${stage}_$tag.png'),
              );
            }
          }

          expect(find.byType(OnBoardingView), findsOneWidget);
          expect(find.byType(ReminderPermissionCard), findsNothing);
          expect(needs, 0);
          expect(p.containsKey(ReminderPermissionSetup.attemptedKey), false);
          await capture('onboarding_first');
          for (var i = 0; i < 2; i++) {
            await tester.tap(find.byWidgetPredicate((w) => w is FilledButton));
            await tester.pump();
            await tester.pump(const Duration(milliseconds: 400));
            await tester.runAsync(() async {
              await Future<void>.delayed(const Duration(milliseconds: 120));
              await tester.pump(const Duration(seconds: 1));
            });
            expect(find.byType(ReminderPermissionCard), findsNothing);
            expect(needs, 0);
          }
          await capture('onboarding_last');
          await tester.tap(find.byWidgetPredicate((w) => w is FilledButton));
          for (var i = 0; i < 10; i++) {
            await tester.pump(const Duration(milliseconds: 100));
          }
          expect(p.getBool('onboardingSeen'), true);
          expect(find.byType(OnBoardingView), findsNothing);
          expect(find.byType(ReminderPermissionCard), findsOneWidget);
          await capture('permission_after');
          await tester.pump(const Duration(seconds: 3));
          expect(requests, 1);
          request.complete();
          for (var i = 0; i < 10; i++) {
            await tester.pump(const Duration(milliseconds: 100));
          }
          expect(find.byType(ReminderPermissionCard), findsNothing);
          router.go('/onboarding');
          await tester.pump();
          await tester.pump(const Duration(seconds: 1));
          await tester.runAsync(() async {
            await Future<void>.delayed(const Duration(milliseconds: 120));
            await tester.pump(const Duration(seconds: 1));
          });
          router.go('/home');
          await tester.pump();
          await tester.pump(const Duration(seconds: 1));
          await tester.runAsync(() async {
            await Future<void>.delayed(const Duration(milliseconds: 120));
            await tester.pump(const Duration(seconds: 1));
          });
          expect(find.byType(ReminderPermissionCard), findsNothing);
          expect(requests, 1);
          expect(needs, 1);
          await tester.pumpWidget(const SizedBox.shrink());
          router.dispose();
        },
      );
    }
  }
}
