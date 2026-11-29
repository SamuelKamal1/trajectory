import 'dart:io';
import 'dart:ui' as ui;

import 'package:flutter/rendering.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:trajectory/core/locale/localization_delegates.dart';
import 'package:trajectory/core/locale/locale_cubit.dart';
import 'package:trajectory/core/theme/app_theme.dart';
import 'package:trajectory/core/theme/app_theme.dart';
import 'package:trajectory/features/Goals/data/models/models.dart';
import 'package:trajectory/features/Goals/presentation/bloc/goal_form_cubit.dart';
import 'package:trajectory/features/Goals/presentation/views/widgets/quantitative_goal_fields.dart';

ThemeData _withFont(ThemeData base, String lang) => base.copyWith(
  textTheme: base.textTheme.apply(
    fontFamily: lang == 'ar' ? 'NotoSansArabic' : 'Roboto',
  ),
);

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  setUpAll(() async {
    Future<void> load(String family, String path) async {
      final bytes = await File(path).readAsBytes();
      await (FontLoader(
        family,
      )..addFont(Future.value(ByteData.sublistView(bytes)))).load();
    }

    await load('Roboto', 'test/fonts/Roboto.ttf');
    await load('NotoSansArabic', 'test/fonts/NotoSansArabic.ttf');
    final icons = File(
      '${Platform.environment['FLUTTER_ROOT']}/bin/cache/artifacts/'
      'material_fonts/MaterialIcons-Regular.otf',
    );
    if (icons.existsSync()) {
      await load('MaterialIcons', icons.path);
    }
  });

  Future<void> pumpForm(
    WidgetTester tester,
    GoalFormCubit cubit,
    String lang,
    GlobalKey boundary, {
    bool dark = false,
  }) async {
    tester.view.physicalSize = const Size(390, 800);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);
    await tester.pumpWidget(
      MaterialApp(
        locale: Locale(lang),
        supportedLocales: LocaleCubit.supported,
        localizationsDelegates: appLocalizationsDelegates,
        // The app's real themes, only with the test fonts applied.
        theme: _withFont(dark ? AppTheme.dark() : AppTheme.light(), lang),
        home: Scaffold(
          body: RepaintBoundary(
            key: boundary,
            child: ColoredBox(
              color: dark ? const Color(0xFF121212) : Colors.white,
              child: Padding(
                padding: const EdgeInsets.all(20),
                child: SingleChildScrollView(
                  child: Form(child: QuantitativeGoalFields(viewModel: cubit)),
                ),
              ),
            ),
          ),
        ),
      ),
    );
    await tester.pumpAndSettle();
  }

  for (final lang in ['en', 'ar']) {
    testWidgets('checkbox toggles the flag and the goal carries it ($lang)', (
      tester,
    ) async {
      final cubit = GoalFormCubit();
      addTearDown(cubit.close);
      final boundary = GlobalKey();
      await pumpForm(tester, cubit, lang, boundary);
      final label = lang == 'en' ? 'Each unit separately' : 'كل وحدة لوحدها';
      expect(find.text(label), findsOneWidget);
      final box = find.byKey(const ValueKey('splitUnitsCheckbox'));
      expect(tester.widget<Checkbox>(box).value, false);
      expect(cubit.state.splitUnits, false);

      await tester.runAsync(() async {
        final image =
            await (boundary.currentContext!.findRenderObject()!
                    as RenderRepaintBoundary)
                .toImage();
        final data = await image.toByteData(format: ui.ImageByteFormat.png);
        Directory('/tmp/shots').createSync(recursive: true);
        File(
          '/tmp/shots/form_${lang}_off.png',
        ).writeAsBytesSync(data!.buffer.asUint8List());
      });

      await tester.tap(box);
      await tester.pumpAndSettle();
      expect(cubit.state.splitUnits, true);
      expect(tester.widget<Checkbox>(box).value, true);

      cubit.titleController.text = 'Course';
      cubit.targetValueController.text = '10';
      cubit.unitController.text = 'videos';
      cubit.setStartDate(DateTime.utc(2026, 1, 1));
      cubit.setDeadline(DateTime.utc(2026, 1, 5));
      expect(cubit.createGoal().splitUnits, true);

      await tester.runAsync(() async {
        final image =
            await (boundary.currentContext!.findRenderObject()!
                    as RenderRepaintBoundary)
                .toImage();
        final data = await image.toByteData(format: ui.ImageByteFormat.png);
        File(
          '/tmp/shots/form_${lang}_on.png',
        ).writeAsBytesSync(data!.buffer.asUint8List());
      });
      await tester.tap(box);
      await tester.pumpAndSettle();
      expect(cubit.createGoal().splitUnits, false);
      expect(tester.takeException(), isNull);
    });
  }

  for (final lang in ['en', 'ar']) {
    testWidgets('dark theme render ($lang)', (tester) async {
      final cubit = GoalFormCubit()..setSplitUnits(true);
      addTearDown(cubit.close);
      final boundary = GlobalKey();
      await pumpForm(tester, cubit, lang, boundary, dark: true);
      await tester.runAsync(() async {
        final image =
            await (boundary.currentContext!.findRenderObject()!
                    as RenderRepaintBoundary)
                .toImage();
        final data = await image.toByteData(format: ui.ImageByteFormat.png);
        Directory('/tmp/shots').createSync(recursive: true);
        File(
          '/tmp/shots/form_${lang}_dark.png',
        ).writeAsBytesSync(data!.buffer.asUint8List());
      });
      expect(tester.takeException(), isNull);
    });
  }

  testWidgets('editing a goal starts from its saved flag', (tester) async {
    final goal = Goal(
      id: 'g',
      title: 'g',
      type: GoalType.quantitative,
      startDate: DateTime.utc(2026, 1, 1),
      deadline: DateTime.utc(2026, 1, 5),
      targetValue: 5,
      unit: 'videos',
      splitUnits: true,
    );
    final cubit = GoalFormCubit(initialGoal: goal);
    addTearDown(cubit.close);
    await pumpForm(tester, cubit, 'en', GlobalKey());
    expect(
      tester
          .widget<Checkbox>(find.byKey(const ValueKey('splitUnitsCheckbox')))
          .value,
      true,
    );
    expect(cubit.createGoal().splitUnits, true);
  });
}
