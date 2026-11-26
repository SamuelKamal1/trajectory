import 'package:material_ui/material_ui.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:trajectory/core/widgets/app_snakbars.dart';

void main() {
  for (final accessible in [false, true]) {
    testWidgets(
      'action snackbar expires after seven seconds accessible=$accessible',
      (tester) async {
        late BuildContext c;
        await tester.pumpWidget(
          MaterialApp(
            home: MediaQuery(
              data: MediaQueryData(accessibleNavigation: accessible),
              child: Scaffold(
                body: Builder(
                  builder: (context) {
                    c = context;
                    return const SizedBox();
                  },
                ),
              ),
            ),
          ),
        );
        var undone = false;
        AppSnakbars.showSuccess(
          c,
          message: 'Skipped',
          duration: const Duration(seconds: 7),
          action: SnackBarAction(
            label: 'Undo',
            onPressed: () {
              undone = true;
            },
          ),
        );
        await tester.pumpAndSettle();
        await tester.pump(const Duration(seconds: 6));
        expect(find.text('Skipped'), findsOneWidget);
        await tester.pump(const Duration(seconds: 1));
        await tester.pumpAndSettle();
        expect(find.byType(SnackBar), findsNothing);
        expect(undone, false);
      },
    );
  }
  testWidgets('Undo remains usable before timeout and next snackbar expires', (
    tester,
  ) async {
    late BuildContext c;
    await tester.pumpWidget(
      MaterialApp(
        home: Scaffold(
          body: Builder(
            builder: (context) {
              c = context;
              return const SizedBox();
            },
          ),
        ),
      ),
    );
    var undone = false;
    AppSnakbars.showSuccess(
      c,
      message: 'Skipped',
      duration: const Duration(seconds: 7),
      action: SnackBarAction(
        label: 'Undo',
        onPressed: () {
          undone = true;
          AppSnakbars.showSuccess(
            c,
            message: 'Restored',
            duration: const Duration(seconds: 7),
          );
        },
      ),
    );
    await tester.pumpAndSettle();
    await tester.pump(const Duration(seconds: 6));
    await tester.tap(find.text('Undo'));
    await tester.pumpAndSettle();
    expect(undone, true);
    expect(find.text('Restored'), findsOneWidget);
    await tester.pump(const Duration(seconds: 7));
    await tester.pumpAndSettle();
    expect(find.byType(SnackBar), findsNothing);
  });
}
