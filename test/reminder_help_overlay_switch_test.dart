import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:trajectory/core/notifications/overlay_opt_in.dart';
import 'package:trajectory/features/Settings/presentation/views/widgets/release_help.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  Future<({List<bool> writes, void Function() grant})> pumpHelp(
    WidgetTester tester, {
    required bool allowed,
  }) async {
    SharedPreferences.setMockInitialValues({'notificationsEnabled': true});
    var permission = allowed;
    var stored = false;
    final writes = <bool>[];
    final optIn = OverlayOptIn(
      read: () async => (allowed: permission, enabled: stored),
      write: (value) async {
        stored = value;
        writes.add(value);
      },
      openSettings: () async {},
    );
    await tester.pumpWidget(
      MaterialApp(home: ReminderHelpView(overlayOptIn: optIn)),
    );
    await tester.pumpAndSettle();
    return (writes: writes, grant: () => permission = true);
  }

  SwitchListTile tile(WidgetTester tester) =>
      tester.widget<SwitchListTile>(find.byType(SwitchListTile));

  testWidgets('popup switch stays off when Android has not allowed it', (
    tester,
  ) async {
    final setup = await pumpHelp(tester, allowed: false);
    expect(tile(tester).value, isFalse);

    await tester.tap(find.byType(SwitchListTile));
    await tester.pumpAndSettle();

    expect(tile(tester).value, isFalse);
    expect(setup.writes, isNot(contains(true)));
  });

  testWidgets('popup switch turns on when the permission is granted', (
    tester,
  ) async {
    final setup = await pumpHelp(tester, allowed: true);

    await tester.tap(find.byType(SwitchListTile));
    await tester.pumpAndSettle();

    expect(tile(tester).value, isTrue);
    expect(setup.writes, contains(true));
  });

  testWidgets('granting on the Android screen finishes the tap', (
    tester,
  ) async {
    final setup = await pumpHelp(tester, allowed: false);
    await tester.tap(find.byType(SwitchListTile));
    await tester.pumpAndSettle();
    expect(tile(tester).value, isFalse);

    setup.grant();
    tester.binding.handleAppLifecycleStateChanged(AppLifecycleState.resumed);
    await tester.pumpAndSettle();

    expect(tile(tester).value, isTrue);
  });
}
