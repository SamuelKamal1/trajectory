import 'dart:io';
import 'package:shared_preferences/shared_preferences.dart';

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:flutter_localizations/flutter_localizations.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:trajectory/core/backup/backup_file_exporter.dart';
import 'package:trajectory/core/backup/backup_service.dart';
import 'package:trajectory/features/DailyActions/presentation/bloc/daily_action_cubit.dart';
import 'package:trajectory/features/Goals/presentation/bloc/goal_cubit.dart';
import 'package:trajectory/features/Settings/presentation/views/widgets/backup_settings_section.dart';
import 'package:trajectory/l10n/app_localizations.dart';

class FakeBackup extends BackupService {
  String? imported;
  @override
  Future<String> exportJson() async =>
      '{"format":"trajectory-backup","title":"قراءة"}';
  @override
  Future<BackupImportResult> importJson(
    String source, {
    bool replaceAll = false,
  }) async {
    if (source == 'bad') throw const FormatException('Invalid backup');
    imported = source;
    return const BackupImportResult(goalsImported: 1, actionsImported: 2);
  }
}

class FakeExporter extends BackupFileExporter {
  Uri? destination = Uri.parse('content://documents/backup.json');
  Object? error;
  String? json;
  @override
  Future<Uri?> save(String json, String dialogTitle) async {
    this.json = json;
    if (error != null) throw error!;
    return destination;
  }
}

class QuietGoals extends GoalCubit {
  @override
  Future<void> loadGoals() async {}
}

class QuietActions extends DailyActionCubit {
  @override
  Future<void> loadToday() async {}
}

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();
  setUp(() {
    SharedPreferences.setMockInitialValues({});
  });
  setUpAll(() async {
    for (final family in ['Roboto', 'Ahem', 'NotoSansArabic']) {
      final loader = FontLoader(family);
      for (final font in ['NotoSansArabic.ttf']) {
        final bytes = await File('test/fonts/$font').readAsBytes();
        loader.addFont(Future.value(ByteData.sublistView(bytes)));
      }
      await loader.load();
    }
    final icons = await File(
      '${Platform.environment['FLUTTER_ROOT'] ?? '/tmp/flutter'}/bin/cache/artifacts/material_fonts/MaterialIcons-Regular.otf',
    ).readAsBytes();
    await (FontLoader(
      'MaterialIcons',
    )..addFont(Future.value(ByteData.sublistView(icons)))).load();
  });
  Future<void> pump(
    WidgetTester tester,
    FakeBackup service,
    FakeExporter exporter, {
    String locale = 'en',
    double width = 390,
  }) async {
    tester.view.physicalSize = Size(width, 844);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);
    await tester.pumpWidget(
      MultiBlocProvider(
        providers: [
          BlocProvider<GoalCubit>(create: (_) => QuietGoals()),
          BlocProvider<DailyActionCubit>(create: (_) => QuietActions()),
        ],
        child: MaterialApp(
          locale: Locale(locale),
          localizationsDelegates: const [
            AppLocalizations.delegate,
            GlobalMaterialLocalizations.delegate,
            GlobalWidgetsLocalizations.delegate,
            GlobalCupertinoLocalizations.delegate,
          ],
          supportedLocales: AppLocalizations.supportedLocales,
          debugShowCheckedModeBanner: false,
          theme: ThemeData(
            fontFamily: 'NotoSansArabic',
            fontFamilyFallback: const ['NotoSansArabic'],
          ),
          home: Scaffold(
            body: RepaintBoundary(
              key: const Key('capture'),
              child: ColoredBox(
                color: Colors.white,
                child: BackupSettingsSection(
                  backupService: service,
                  exporter: exporter,
                ),
              ),
            ),
          ),
        ),
      ),
    );
    await tester.pump();
    await tester.pump(const Duration(seconds: 1));
  }

  test('same instant and clock rollback never reuse a backup filename', () {
    final now = DateTime.utc(2026, 11, 23);
    final a = BackupFileExporter.nextFileName(now: now);
    final b = BackupFileExporter.nextFileName(now: now);
    final c = BackupFileExporter.nextFileName(
      now: now.subtract(const Duration(days: 1)),
    );
    expect({a, b, c}, hasLength(3));
    expect(a, endsWith('.json'));
  });
  testWidgets('chosen destination success, JSON preserved', (tester) async {
    final service = FakeBackup();
    final exporter = FakeExporter();
    await pump(tester, service, exporter);
    await tester.tap(find.text('Export data'));
    await tester.pump();
    await tester.pump(const Duration(seconds: 1));
    expect(exporter.json, await service.exportJson());
    expect(find.textContaining('location you chose'), findsOneWidget);
    expect(find.textContaining('app_flutter'), findsNothing);
  });
  testWidgets('cancelling save makes no success claim and allows retry', (
    tester,
  ) async {
    final exporter = FakeExporter()..destination = null;
    await pump(tester, FakeBackup(), exporter);
    await tester.tap(find.text('Export data'));
    await tester.pump();
    await tester.pump(const Duration(seconds: 1));
    expect(find.byType(AlertDialog), findsNothing);
    exporter.destination = Uri.parse('content://saved');
    await tester.tap(find.text('Export data'));
    await tester.pump();
    await tester.pump(const Duration(seconds: 1));
    expect(find.textContaining('location you chose'), findsOneWidget);
  });
  testWidgets('provider write failure is not success', (tester) async {
    final exporter = FakeExporter()
      ..error = const FileSystemException('write failed');
    await pump(tester, FakeBackup(), exporter);
    await tester.tap(find.text('Export data'));
    await tester.pump();
    await tester.pump(const Duration(seconds: 1));
    expect(find.textContaining('Export failed:'), findsOneWidget);
    expect(find.textContaining('location you chose'), findsNothing);
  });
  testWidgets('paste migration requires confirmation and explicit import', (
    tester,
  ) async {
    final service = FakeBackup();
    await pump(tester, service, FakeExporter());
    await tester.tap(find.text('Import backup text'));
    await tester.pump();
    await tester.pump(const Duration(seconds: 1));
    expect(service.imported, isNull);
    await tester.tap(find.text('Continue'));
    await tester.pump();
    await tester.pump(const Duration(seconds: 1));
    await tester.enterText(find.byType(TextField), 'old backup JSON');
    expect(service.imported, isNull);
    await tester.tap(find.text('Import data').last);
    await tester.pump();
    await tester.pump(const Duration(seconds: 1));
    expect(service.imported, 'old backup JSON');
    expect(find.textContaining('Imported 1 goals'), findsOneWidget);
    expect(tester.takeException(), isNull);
  });
  testWidgets('invalid pasted backup surfaces validation error', (
    tester,
  ) async {
    await pump(tester, FakeBackup(), FakeExporter());
    await tester.tap(find.text('Import backup text'));
    await tester.pump();
    await tester.pump(const Duration(seconds: 1));
    await tester.tap(find.text('Continue'));
    await tester.pump();
    await tester.pump(const Duration(seconds: 1));
    await tester.enterText(find.byType(TextField), 'bad');
    await tester.tap(find.text('Import data').last);
    await tester.pump();
    await tester.pump(const Duration(seconds: 1));
    expect(
      find.textContaining('Import failed: Invalid backup'),
      findsOneWidget,
    );
  });
  for (final width in [320.0, 390.0]) {
    testWidgets('Arabic export and paste UI at $width', (tester) async {
      await pump(
        tester,
        FakeBackup(),
        FakeExporter(),
        locale: 'ar',
        width: width,
      );
      await expectLater(
        find.byKey(const Key('capture')),
        matchesGoldenFile('goldens/backup_ar_${width.toInt()}.png'),
      );
      await tester.tap(find.text('استيراد نسخة من النص'));
      await tester.pump();
      await tester.pump(const Duration(seconds: 1));
      await tester.tap(find.text('متابعة'));
      await tester.pump();
      await tester.pump(const Duration(seconds: 1));
      await expectLater(
        find.byType(MaterialApp),
        matchesGoldenFile('goldens/backup_paste_ar_${width.toInt()}.png'),
      );
      expect(tester.takeException(), isNull);
    });
  }
}
