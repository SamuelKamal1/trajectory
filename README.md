# Trajectory

[![CI](https://github.com/SamuelKamal13/trajectory/actions/workflows/ci.yml/badge.svg)](https://github.com/SamuelKamal13/trajectory/actions/workflows/ci.yml)

An offline goal and daily-action tracker built with Flutter.

Turn a goal like "Read 100 pages by June 10" into a realistic day-by-day
plan, then check off each day's action as you go. Progress is derived from
the actions you complete, and the plan recalculates when you fall behind,
skip a day, or edit the goal.

## Features

- **Quantitative goals** — target amount, unit, start date and deadline. The
  planner splits the remaining work across the available days, distributing
  rounding remainders so the daily amounts always add up to the exact target.
- **Recurring goals** — daily, weekly or monthly habits with an optional
  duration per session, tracked per occurrence.
- **Daily Actions screen** — today's plan plus overdue actions, starting
  with the last two weeks; a "Show older overdue actions" button reaches
  further back, with complete, undo and skip for every action.
- **Automatic schedule health** — goals are flagged on track, at risk or off
  track from their progress and deadline; missed days are detected and the
  future pace is recalculated.
- **Plan statistics on goal details** — required daily pace, forecasted
  completion date (from the average completion rate so far), completed days
  and missed days.
- **Dark theme** — follows the phone by default, with an in-app
  Light/Dark override in Settings; the light palette is unchanged.
- **Arabic localization** — full Arabic UI with automatic RTL layout,
  Arabic month names in dates, and pluralized counts; language follows the
  phone or can be forced in Settings. Domain error identities stay in
  English (they are asserted by the logic tests).
- **Activity chart** — the goal details screen shows the last 14 days of a
  goal as bars: completed amount against the planned track, with missed
  days highlighted.
- **Configurable daily reminder** — pick the reminder time in Settings
  (default 9:00 AM); the repeating local notification is rescheduled after
  reboot and follows the on/off switch (Android/iOS via
  flutter_local_notifications).
- **Backup and restore** — export every goal and action to a versioned JSON
  file and import it later (new phone, reinstall). Import is atomic: the
  whole file is validated before anything is written, so a corrupt or
  partial file changes nothing. Goals are merged by id — a backup goal whose
  id matches an existing goal overwrites it (including its actions); the
  Settings screen states this before you choose a file.
- **Whole-number display** — planned and completed amounts always render
  rounded to the nearest integer; the planner and database keep their full
  two-decimal precision internally.
- **Small-screen safe** — dates render in a short form ("Nov 23, 2026") and
  every date-bearing layout is regression-tested at 320px width, 3x text
  scaling and RTL direction.
- **Offline persistence** — goals and actions live in a local SQLite
  database (sqflite on Android/iOS, sqflite_common_ffi on desktop), with
  schema versioning and migrations.

## Screenshots

Rendered from the app's real widgets via the widget-test harness in
`test/screenshot_test.dart` (seeded demo data, phone viewport). These are
widget captures, not photographs of a physical device.

| Home | Goals | Daily Actions | Goal Details | Settings |
|------|-------|---------------|--------------|----------|
| ![Home](screenshots/home.png) | ![Goals](screenshots/goals.png) | ![Daily Actions](screenshots/daily_actions.png) | ![Goal Details](screenshots/goal_details.png) | ![Settings](screenshots/settings.png) |

## Architecture

Feature-based MVVM with Cubits:

```text
View
  -> GoalCubit / DailyActionCubit (presentation)
    -> GoalPlanningService / GoalStatsService (pure domain logic)
    -> Repository (data access)
      -> SQLite
```

The confirmed planning rules are recorded in
[docs/domain-rules.md](docs/domain-rules.md) and the feature roadmap in
[docs/goal-planning-specification.md](docs/goal-planning-specification.md).

Key packages: flutter_bloc, go_router, sqflite / sqflite_common_ffi,
shared_preferences, flutter_local_notifications, timezone,
file_picker, path_provider.

### UI framework note

The minimum toolchain is **Flutter 3.38 / Dart 3.10**. On Flutter 3.47+ the
analyzer reports info-level notices that `package:flutter/material.dart` is
deprecated in favor of `package:material_ui` (maintained in the official
[flutter/packages](https://github.com/flutter/packages/tree/main/packages/material_ui)
repository); that migration is intentionally deferred so the app keeps working
on Flutter 3.38+, and no suppressions are used. CI runs
`.github/workflows/ci.yml` on both **Flutter 3.38.10** (the supported floor,
fully clean) and **Flutter 3.50.1** (newest stable; the info notices above are
expected there).

## Getting started

Requires Flutter 3.38 or newer (CI-tested on 3.38.10 and 3.50.1 stable).

```bash
flutter pub get
flutter run
```

## Testing

```bash
flutter analyze   # zero issues
flutter test      # unit, repository, cubit, widget and screen tests
```

The suite covers the planning service, the goal statistics service, the
SQLite repositories (including migrations and idempotent action
generation), the backup round-trip and its failure safety, the reminder
scheduling logic, the Cubits, the main widget flows, and small-screen /
large-text / RTL layout regressions. `test/screenshot_test.dart` doubles as
the screenshot generator (see its header comment) and as a smoke test that
every main screen renders without layout exceptions.

## Trial build 1.0.4 (display name and theme fixes)

This complete source matches the Android test app now displayed as **Trajectory**,
application ID `com.example.trajectory.backupfix`, version `1.0.4+5`.
The package and signer are unchanged from Backup Fix 1.0.1 to 1.0.3, so this APK
updates those trial versions. Only the visible app name has been restored.
It installs beside `com.example.trajectory`, not over it. Their databases are separate.
This is a sideload trial, not a store release. Signing custody for a final release
is intentionally deferred. No signing keys are included. Your own rebuild uses
its own local Android Debug key and cannot be assumed to update this supplied APK.

### Backup migration
1. Keep the old app installed. Export Data, then Copy backup to copy its JSON text.
2. In the new app's Settings choose Import backup text, review the merge warning,
   paste the full text, and explicitly import. File-based JSON import still works.
3. Check the restored goals/actions, then export from the new app. Android's
   document Save dialog lets you choose Downloads or another provider. Saving is
   only reported successful after the provider writes the bytes; cancel is not success.
4. Verify the JSON outside the app before deleting either installation. Clipboard
   text can be sensitive; do not paste it into chats or unrelated services.

The backup format and existing same-ID import/merge behavior are unchanged.
Exports use distinct microsecond-based filenames with a monotonic in-process
fallback, avoiding the previous same-minute overwrite. No automatic sharing occurs.

### Build and tests
Use Flutter 3.38.10 / Dart 3.10.9, JDK 17, Android platform 36, the Flutter-selected
NDK, and SDK CMake 3.22.1 (including Ninja on PATH). Minimum Android API is 24.
Gradle wrapper scripts/JAR and pubspec.lock are included. Set ANDROID_HOME and
FLUTTER_ROOT for your own installation; do not commit local.properties.

```sh
flutter pub get
flutter gen-l10n
flutter analyze
flutter test --concurrency=1
flutter build apk --release --android-skip-build-dependency-validation
```

On the constrained build machine R8 code shrinking and resource shrinking are
disabled for this trial, and Gradle uses one worker, no parallel builds and Kotlin
in-process. These settings affect build size/performance, not backup format.
The delivered universal APK contains ARM64, ARMv7 and x86_64 native libraries. No emulator/device runtime
or notification delivery was verified. Save-dialog/widget tests simulate platform
responses, so real Android document-provider behavior still needs device testing.

UI changes: three-letter English month names in the Home header, one percentage
per goal card, and no per-card schedule status text of any kind. Top summary/filter labels and other
schedule filters remain. No upstream GitHub changes were made.

Home date language now follows the active app locale immediately. Arabic Home month names are full (يناير through ديسمبر), as requested; English stays Jan through Dec. Date values in storage and existing other date displays are unchanged. Regression tests cover all twelve month names in both languages and switching English-Arabic-English without restart.

Theme fixes in 1.0.4: Goals summary and Goal Details descriptions, labels, dates,
notes, statistics and dialogs follow the active theme. Goal cards now rebuild their
own surface colors on theme changes, including goals saved in either mode and
reloaded from SQLite. No database colors, schema change or data migration is needed.
134 automated tests pass; static analysis is clean. Light/dark widget pixels were
inspected, including loaded stats and chart. No physical Android device was used.


## Trial 1.0.5+6
See CHANGELOG_AR_1.0.5.md for the complete repair record and known limits. Flutter 3.38.10. Run flutter pub get, flutter analyze, flutter test, then flutter build apk --release. Trial package remains com.example.trajectory.backupfix. No signing key is included; provide your own for future custody. This archive matches the delivered source, not a store release.


## Trial 1.0.6+7
See CHANGELOG_AR_1.0.6.md for the current per-concern accounting and remaining physical acceptance limits.

## 1.0.7 trial update
See CHANGELOG_AR_1.0.7.md. Android background reminders use a native local SQLite check at each configured alert slot; not a verified physical-device delivery guarantee. Native timing tests: cd android && ./gradlew :app:testReleaseUnitTest.

## 1.0.8 UI trial
See CHANGELOG_AR_1.0.8.md. No background-reminder behavior or database-schema change in this revision.

## 1.0.9 exact-access, privacy and backup revision
See CHANGELOG_AR_1.0.9.md. Android uses user-granted SCHEDULE_EXACT_ALARM with inexact fallback, a separate deduplicated inexact safety alarm, and a hard end boundary. No test-notification button, no USE_EXACT_ALARM. Permission grant/revocation, battery restrictions and delivery require physical-device acceptance. App Settings links do not grant permissions themselves.

The in-app bilingual privacy policy describes the current beta. Android automatic cloud backup is disabled and both old/new backup rules exclude application data from cloud backup and device transfer. OEM transfer behavior and earlier backups remain caveats. JSON exports are unencrypted.

New backups include allowlisted preferences. Merge remains the default. Full replace requires two explicit confirmations and removes current goals/actions/progress/recovery/settings database contents; backups lacking portable preferences keep current SharedPreferences. A transaction-journal entry replays portable preferences on next launch if interrupted. Native permissions are never imported. Old v1 documents remain supported. This extends the v1 format with optional fields; use1.0.9 or newer to restore preferences/full-replace behavior.

Current trial package/signing identity unchanged. This is still not a production store release.


## 1.0.10+11
Once-only first-open Android notification/exact-access setup, including upgrade. Already granted/not required steps skip; reminder-off preference is preserved. Passive sync never opens permission prompts. Access needs system approval and actual phone delivery remains unverified. See CHANGELOG_AR_1.0.10.md.


## 1.0.11+12
Permission setup now starts only in the main-app shell after onboarding completes, never over splash/onboarding. Existing once-only attempts remain consumed. Use Settings for permission changes without data loss. See CHANGELOG_AR_1.0.11.md.


## 1.0.12+13
Reversible skip with transactional plan changes, explicit deadline-extension consent and optional short-lived Android overlay reminders. See CHANGELOG_AR_1.0.12.md. Same package/signer. Device-specific overlay delivery not verified. No GitHub push.


## 1.0.13+14
Optional uncapped pending-reminder overlay using a declared specialUse foreground service with ongoing Stop notification. Waits for unlock while service survives, no forced wake. App-matching native popup. Play review and physical-device/OEM acceptance remain open. See CHANGELOG_AR_1.0.13.md.


## 1.0.14+15
Skip/Undo uses the existing app snackbar style. Popup switch colors match notifications in both themes. No native reminder or data changes. 278 Flutter tests pass. User reports popup and notifications working on his phone; individual lock/OEM scenarios remain unconfirmed. See CHANGELOG_AR_1.0.14.md.


## 1.0.15+16
Explicitly disable snackbar persistence so action snackbars dismiss after their intended duration. Seven-second Skip/Undo window and visuals unchanged. 281 Flutter tests pass including red/green timeout reproduction, accessibility mode and Undo near expiry. See CHANGELOG_AR_1.0.15.md.
