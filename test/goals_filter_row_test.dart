// Regression test: the selected "Completed" chip must stay fully inside
// the filter row's outer frame. TextButton's default 64px minimum width
// made real chips wider than GoalsFilterRow's label measurement, so at
// some widths the row chose the non-scrolling layout and the last chip
// painted past the frame's right border (reported on build 32).
import 'dart:io';

import 'package:material_ui/material_ui.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:trajectory/features/Goals/presentation/views/widgets/goals_filter_buttons.dart';
import 'package:trajectory/features/Goals/presentation/views/widgets/goals_filter_row.dart';

const _filters = ['All', 'On Track', 'Off Track', 'At Risk', 'Completed'];

Future<void> _loadFonts() async {
  final bytes = await File('test/fonts/Roboto.ttf').readAsBytes();
  final loader = FontLoader('Roboto')
    ..addFont(Future.value(ByteData.sublistView(bytes)));
  await loader.load();
  // See screenshot_test.dart: theme-less fallback family name in tests.
  await (FontLoader(
    'Ahem',
  )..addFont(Future.value(ByteData.sublistView(bytes)))).load();
}

Future<void> _pumpRow(
  WidgetTester tester, {
  required double width,
  required int selectedIndex,
}) async {
  tester.view.physicalSize = Size(width, 300);
  tester.view.devicePixelRatio = 1.0;
  addTearDown(tester.view.reset);
  await tester.pumpWidget(
    MaterialApp(
      home: Scaffold(
        body: Padding(
          padding: const EdgeInsets.symmetric(horizontal: 16),
          child: GoalsFilterRow(
            filters: _filters,
            selectedIndex: selectedIndex,
            onSelected: (_) {},
          ),
        ),
      ),
    ),
  );
  await tester.pumpAndSettle();
}

void main() {
  setUpAll(_loadFonts);

  for (final width in [390.0, 375.0, 360.0, 340.0, 320.0]) {
    testWidgets(
      'selected Completed chip stays inside the frame at ${width.toInt()}px',
      (tester) async {
        await _pumpRow(tester, width: width, selectedIndex: 4);
        expect(tester.takeException(), isNull);

        final rowRect = tester.getRect(find.byType(GoalsFilterRow));
        final chips = find.byType(GoalsFilterButtons);
        expect(chips, findsNWidgets(_filters.length));
        for (var i = 0; i < _filters.length; i++) {
          final chipRect = tester.getRect(chips.at(i));
          // In the scrollable fallback the trailing chips legitimately
          // extend past the viewport; only assert when the chip is the
          // visible tail of the non-scrolling row.
          final isScrollable = find
              .byType(SingleChildScrollView)
              .evaluate()
              .isNotEmpty;
          if (!isScrollable) {
            expect(
              chipRect.right,
              lessThanOrEqualTo(rowRect.right + 0.5),
              reason:
                  'chip $i (${_filters[i]}) overflows the frame at '
                  '${width.toInt()}px',
            );
            expect(
              chipRect.left,
              greaterThanOrEqualTo(rowRect.left - 0.5),
              reason:
                  'chip $i (${_filters[i]}) overflows the frame at '
                  '${width.toInt()}px',
            );
          }
        }
      },
    );
  }

  testWidgets('unselected row keeps every chip inside the frame at 360px', (
    tester,
  ) async {
    await _pumpRow(tester, width: 360, selectedIndex: 0);
    expect(tester.takeException(), isNull);
    final rowRect = tester.getRect(find.byType(GoalsFilterRow));
    final chips = find.byType(GoalsFilterButtons);
    if (find.byType(SingleChildScrollView).evaluate().isEmpty) {
      for (var i = 0; i < _filters.length; i++) {
        expect(
          tester.getRect(chips.at(i)).right,
          lessThanOrEqualTo(rowRect.right + 0.5),
        );
      }
    }
  });

  // The real regression guard for the build-32 overflow: GoalsFilterRow
  // decides fit by measuring label width + horizontal padding, so the
  // rendered chips must not be wider than that. TextButton's default 64px
  // minimum width broke the equality and let the row choose the
  // non-scrolling layout while the chips were wider than measured, so the
  // selected chip painted past the frame's right border.
  testWidgets('chips have no minimum-width floor beyond label + padding', (
    tester,
  ) async {
    await _pumpRow(tester, width: 390, selectedIndex: 4);
    expect(tester.takeException(), isNull);
    final chips = find.byType(GoalsFilterButtons);
    // 'All' is 3 characters: far below the old 64px minimum. If the
    // default minimum size ever comes back, this chip is 64px wide again.
    expect(
      tester.getSize(chips.at(0)).width,
      lessThan(64.0),
      reason:
          'short chip regained TextButton default 64px minimum width; '
          'GoalsFilterRow fit measurement no longer matches reality',
    );
    // Every chip is its label + horizontal padding, nothing more.
    for (var i = 0; i < _filters.length; i++) {
      expect(
        tester.getSize(chips.at(i)).width,
        lessThan(120.0),
        reason: 'chip ${_filters[i]} is wider than its label needs',
      );
    }
  });
}
