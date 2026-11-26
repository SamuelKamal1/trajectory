import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:trajectory/core/notifications/reminder_permission_setup.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();
  test(
    'before onboarding neither prompts nor consumes attempt; once after completion',
    () async {
      SharedPreferences.setMockInitialValues({});
      final p = await SharedPreferences.getInstance();
      var requests = 0;
      final s = ReminderPermissionSetup(
        preferences: () async => p,
        needs: () async => (notifications: false, exact: true, overlay: false),
        requestNotifications: () async {},
        requestExact: () async {
          requests++;
        },
        requestOverlay: () async {},
        sync: () async {},
      );
      await s.run((_) async {
        fail('before onboarding');
      });
      expect(p.containsKey(ReminderPermissionSetup.attemptedKey), false);
      await p.setBool('onboardingSeen', true);
      await s.run((_) async {});
      await s.run((_) async {
        fail('repeat');
      });
      expect(requests, 1);
    },
  );
  for (final upgraded in [false, true]) {
    test(
      '${upgraded ? 'upgrade' : 'new install'} asks in order and only once',
      () async {
        SharedPreferences.setMockInitialValues(
          upgraded
              ? {'onboardingSeen': true, 'locale': 'ar'}
              : {'onboardingSeen': true},
        );
        final log = <String>[];
        final s = ReminderPermissionSetup(
          preferences: SharedPreferences.getInstance,
          needs: () async => (notifications: true, exact: true, overlay: false),
          requestNotifications: () async {
            log.add('notifications');
          },
          requestExact: () async {
            log.add('exact');
          },
          requestOverlay: () async {},
          sync: () async {
            log.add('sync');
          },
        );
        await s.run((stage) async {
          log.add(stage.name);
        });
        expect(log, [
          'notifications',
          'notifications',
          'exact',
          'exact',
          'sync',
        ]);
        log.clear();
        await s.run((_) async {
          fail('repeat prompt');
        });
        expect(log, ['sync']);
      },
    );
  }
  for (final n in [false, true]) {
    for (final e in [false, true]) {
      test(
        'version/grant needs notifications=$n exact=$e skips unnecessary screens',
        () async {
          SharedPreferences.setMockInitialValues({'onboardingSeen': true});
          final shown = <PermissionStage>[];
          final requested = <String>[];
          await ReminderPermissionSetup(
            preferences: SharedPreferences.getInstance,
            needs: () async => (notifications: n, exact: e, overlay: false),
            requestNotifications: () async {
              requested.add('notifications');
            },
            requestExact: () async {
              requested.add('exact');
            },
            requestOverlay: () async {},
            sync: () async {
              requested.add('sync');
            },
          ).run((stage) async {
            shown.add(stage);
          });
          expect(shown, [
            if (n) PermissionStage.notifications,
            if (e) PermissionStage.exact,
          ]);
          expect(requested, [if (n) 'notifications', if (e) 'exact', 'sync']);
        },
      );
    }
  }
  test('existing notification-off choice is preserved', () async {
    SharedPreferences.setMockInitialValues({'notificationsEnabled': false});
    int sync = 0;
    await ReminderPermissionSetup(
      preferences: SharedPreferences.getInstance,
      needs: () async {
        fail('no permission query when opted out');
      },
      requestNotifications: () async {
        fail('no notification prompt');
      },
      requestExact: () async {
        fail('no exact prompt');
      },
      requestOverlay: () async {},
      sync: () async {
        sync++;
      },
    ).run((_) async {
      fail('no explanation');
    });
    expect(sync, 1);
    expect(
      (await SharedPreferences.getInstance()).getBool('notificationsEnabled'),
      false,
    );
  });
  test('process interruption/error does not nag and sync still runs', () async {
    SharedPreferences.setMockInitialValues({'onboardingSeen': true});
    int requests = 0;
    int sync = 0;
    final s = ReminderPermissionSetup(
      preferences: SharedPreferences.getInstance,
      needs: () async => (notifications: false, exact: true, overlay: false),
      requestNotifications: () async {},
      requestExact: () async {
        requests++;
        throw StateError('system unavailable');
      },
      requestOverlay: () async {},
      sync: () async {
        sync++;
      },
    );
    await expectLater(s.run((_) async {}), throwsStateError);
    await s.run((_) async {
      fail('repeat');
    });
    expect(requests, 1);
    expect(sync, 2);
  });
  test('popup permission is asked once after onboarding, also on upgrade', () async {
    // Upgrade: the first prompts were already consumed by an older build.
    SharedPreferences.setMockInitialValues({
      'onboardingSeen': true,
      ReminderPermissionSetup.attemptedKey: true,
    });
    final log = <String>[];
    final s = ReminderPermissionSetup(
      preferences: SharedPreferences.getInstance,
      needs: () async => (notifications: true, exact: true, overlay: true),
      requestNotifications: () async => log.add('notifications'),
      requestExact: () async => log.add('exact'),
      requestOverlay: () async => log.add('overlay'),
      sync: () async => log.add('sync'),
    );
    await s.run((stage) async => log.add('show-${stage.name}'));
    expect(log, ['show-overlay', 'overlay', 'sync']);
    log.clear();
    await s.run((_) async => fail('repeat prompt'));
    expect(log, ['sync']);
  });
  test('new install: notifications, exact, then popup, in that order', () async {
    SharedPreferences.setMockInitialValues({'onboardingSeen': true});
    final log = <String>[];
    await ReminderPermissionSetup(
      preferences: SharedPreferences.getInstance,
      needs: () async => (notifications: true, exact: true, overlay: true),
      requestNotifications: () async => log.add('notifications'),
      requestExact: () async => log.add('exact'),
      requestOverlay: () async => log.add('overlay'),
      sync: () async {},
    ).run((_) async {});
    expect(log, ['notifications', 'exact', 'overlay']);
  });
  test('popup already allowed or before onboarding: no prompt', () async {
    SharedPreferences.setMockInitialValues({});
    final s = ReminderPermissionSetup(
      preferences: SharedPreferences.getInstance,
      needs: () async => (notifications: false, exact: false, overlay: false),
      requestNotifications: () async {},
      requestExact: () async {},
      requestOverlay: () async => fail('already allowed'),
      sync: () async {},
    );
    await s.run((_) async => fail('before onboarding'));
    final p = await SharedPreferences.getInstance();
    expect(p.containsKey(ReminderPermissionSetup.overlayAttemptedKey), false);
    await p.setBool('onboardingSeen', true);
    await s.run((_) async => fail('nothing needed'));
  });
}
