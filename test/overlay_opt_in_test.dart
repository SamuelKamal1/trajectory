import 'package:flutter_test/flutter_test.dart';
import 'package:trajectory/core/notifications/overlay_opt_in.dart';

void main() {
  late bool allowed;
  late bool stored;
  late int opens;
  late OverlayOptIn optIn;

  setUp(() {
    allowed = false;
    stored = false;
    opens = 0;
    optIn = OverlayOptIn(
      read: () async => (allowed: allowed, enabled: stored),
      write: (value) async => stored = value,
      openSettings: () async => opens++,
    );
  });

  test('the switch needs both the opt-in and the permission', () {
    expect(OverlayOptIn.showsOn((allowed: false, enabled: true)), isFalse);
    expect(OverlayOptIn.showsOn((allowed: true, enabled: true)), isTrue);
    expect(OverlayOptIn.showsOn((allowed: true, enabled: false)), isFalse);
  });

  test('turning it on without the permission opens Android and keeps it off', () async {
    final status = await optIn.toggle(true);
    expect(opens, 1);
    expect(stored, isFalse);
    expect(OverlayOptIn.showsOn(status), isFalse);
  });

  test('granting on the Android screen completes the tap', () async {
    await optIn.toggle(true);
    allowed = true;
    final status = await optIn.resume();
    expect(stored, isTrue);
    expect(OverlayOptIn.showsOn(status), isTrue);
  });

  test('refusing on the Android screen leaves the opt-in off', () async {
    await optIn.toggle(true);
    final status = await optIn.resume();
    expect(stored, isFalse);
    expect(OverlayOptIn.showsOn(status), isFalse);
  });

  test('turning it on with the permission already granted stores it at once', () async {
    allowed = true;
    final status = await optIn.toggle(true);
    expect(opens, 0);
    expect(stored, isTrue);
    expect(OverlayOptIn.showsOn(status), isTrue);
  });

  test('turning it off clears the opt-in and any pending tap', () async {
    allowed = true;
    stored = true;
    final status = await optIn.toggle(false);
    expect(stored, isFalse);
    expect(OverlayOptIn.showsOn(status), isFalse);
    final after = await optIn.resume();
    expect(stored, isFalse);
    expect(OverlayOptIn.showsOn(after), isFalse);
  });
}
