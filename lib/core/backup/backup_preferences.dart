import 'dart:convert';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:sqflite/sqflite.dart';

/// Only known non-secret app preferences are portable. Pending writes are
/// journaled in the same SQLite transaction as restored data, then replayed on
/// launch before reminder scheduling, so a process interruption is recoverable.
abstract class BackupPreferences {
  static const defaults = <String, Object>{
    'notificationsEnabled': true,
    'reminderHour': 9,
    'reminderMinute': 0,
    'reminderEndMinutes': 1260,
    'reminderIntervalMinutes': 120,
    'themeMode': 'system',
    'onboardingSeen': false,
    'locale': 'system',
  };
  static const pendingKey = 'restore_preferences_pending';
  static Future<Map<String, Object>> export() async {
    final p = await SharedPreferences.getInstance();
    return {for (final k in defaults.keys) k: p.get(k) ?? defaults[k]!};
  }

  static Map<String, Object> validate(Object? raw) {
    if (raw is! Map) throw const FormatException('Invalid preferences');
    final p = <String, Object>{};
    for (final k in defaults.keys) {
      if (!raw.containsKey(k)) continue;
      final v = raw[k];
      final valid = switch (k) {
        'notificationsEnabled' || 'onboardingSeen' => v is bool,
        'themeMode' => ['system', 'light', 'dark'].contains(v),
        'locale' => ['ar', 'en', 'system'].contains(v),
        'reminderHour' => v is int && v >= 0 && v <= 23,
        'reminderMinute' => v is int && v >= 0 && v <= 59,
        'reminderEndMinutes' => v is int && v >= 0 && v <= 1439,
        'reminderIntervalMinutes' =>
          v is int && [30, 60, 120, 180, 240].contains(v),
        _ => false,
      };
      if (!valid) throw const FormatException('Invalid preferences');
      p[k] = v as Object;
    }
    final start =
        (p['reminderHour'] as int? ?? 9) * 60 +
        (p['reminderMinute'] as int? ?? 0);
    if (start > (p['reminderEndMinutes'] as int? ?? 1260)) {
      throw const FormatException('Invalid reminder window');
    }
    return p;
  }

  static Future<void> replay(Database db) async {
    final rows = await db.query(
      'app_settings',
      where: 'key = ?',
      whereArgs: [pendingKey],
    );
    if (rows.isEmpty) return;
    final p = validate(jsonDecode(rows.single['value'] as String));
    final prefs = await SharedPreferences.getInstance();
    for (final key in defaults.keys) {
      final value = key == 'locale' && p[key] == 'system' ? null : p[key];
      final ok = switch (value) {
        bool v => await prefs.setBool(key, v),
        int v => await prefs.setInt(key, v),
        String v => await prefs.setString(key, v),
        _ => await prefs.remove(key),
      };
      if (!ok) {
        throw StateError('Preferences restore pending; restart to retry');
      }
    }
    await db.delete('app_settings', where: 'key = ?', whereArgs: [pendingKey]);
  }
}
