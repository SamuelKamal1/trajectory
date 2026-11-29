import 'dart:convert';
import 'backup_preferences.dart';
import 'package:sqflite/sqflite.dart';

import 'package:trajectory/features/Goals/data/database/goal_database.dart'
    show legacySplitsUnit;
import 'package:trajectory/features/Goals/data/models/models.dart';
import 'package:trajectory/features/Goals/data/repositories/daily_action_repository.dart';
import 'package:trajectory/features/Goals/data/repositories/goal_repository.dart';
import 'package:trajectory/features/Goals/domain/domain.dart';

/// Result of a successful backup import.
class BackupImportResult {
  const BackupImportResult({
    required this.goalsImported,
    required this.actionsImported,
    this.preferencesPending = false,
  });

  final int goalsImported;
  final int actionsImported;
  final bool preferencesPending;
}

/// Exports and imports the user's goals and daily actions as a single JSON
/// document, so data survives reinstalls and phone changes.
///
/// The JSON format is versioned; [importJson] rejects documents it does not
/// recognize with a [FormatException] instead of writing partial data.
class BackupService {
  BackupService({
    GoalRepository? goalRepository,
    DailyActionRepository? actionRepository,
  }) : _goalRepository = goalRepository ?? SqliteGoalRepository(),
       _actionRepository = actionRepository ?? SqliteDailyActionRepository();

  static const String formatName = 'trajectory-backup';
  static const int currentVersion = 1;

  final GoalRepository _goalRepository;
  final DailyActionRepository _actionRepository;

  /// Serializes every goal and its actions into a formatted JSON string.
  Future<String> exportJson() async {
    final sourceRepository = _goalRepository;
    if (sourceRepository is SqliteGoalRepository) {
      await BackupPreferences.replay(await sourceRepository.database);
    }
    final goals = await _goalRepository.getGoals();
    final actions = <DailyAction>[];
    for (final goal in goals) {
      actions.addAll(await _actionRepository.getForGoal(goal.id));
    }
    final repository = _goalRepository;
    final recovery = repository is SqliteGoalRepository
        ? await (await repository.database).query('recovery_archive')
        : const [];
    final document = <String, Object?>{
      'format': formatName,
      'version': currentVersion,
      'preferences': await BackupPreferences.export(),
      'exportedAt': DateTime.now().toUtc().toIso8601String(),
      'goals': goals.map((goal) => goal.toMap()).toList(),
      'dailyActions': actions.map((action) => action.toMap()).toList(),
      if (recovery.isNotEmpty) 'recoveryArchive': recovery,
      if (repository is SqliteGoalRepository)
        'planningSettings': await (await repository.database).query(
          'app_settings',
          where: 'key != ?',
          whereArgs: [BackupPreferences.pendingKey],
        ),
      if (repository is SqliteGoalRepository)
        'progressAdjustments': await (await repository.database).query(
          'progress_adjustments',
        ),
    };
    return const JsonEncoder.withIndent('  ').convert(document);
  }

  /// Validates and restores a backup produced by [exportJson].
  ///
  /// Goals are upserted by id; each imported goal's existing actions are
  /// replaced by the backup's actions so repeated imports stay idempotent.
  Future<BackupImportResult> importJson(
    String source, {
    bool replaceAll = false,
  }) async {
    final Object? decoded;
    try {
      decoded = jsonDecode(source);
    } on FormatException {
      throw const FormatException('The file is not valid JSON.');
    }
    if (decoded is! Map<String, Object?>) {
      throw const FormatException('The file is not a Trajectory backup.');
    }
    if (decoded['format'] != formatName) {
      throw const FormatException('The file is not a Trajectory backup.');
    }
    final version = decoded['version'];
    if (version != currentVersion) {
      throw FormatException('Unsupported backup version: $version.');
    }
    final restoredPreferences = decoded.containsKey('preferences')
        ? BackupPreferences.validate(decoded['preferences'])
        : null;
    final goalsJson = decoded['goals'];
    final actionsJson = decoded['dailyActions'];
    if (goalsJson is! List || actionsJson is! List) {
      throw const FormatException('The backup is missing its data.');
    }

    // Parse everything before writing anything, so a corrupt entry rejects
    // the whole import instead of leaving half-restored data.
    final goals = <Goal>[];
    final actions = <DailyAction>[];
    try {
      for (final item in goalsJson) {
        final map = Map<String, Object?>.from(item as Map);
        // Backups made before the per-goal choice have no flag: keep the
        // behavior the old unit list gave those goals.
        if (!map.containsKey('split_units')) {
          final unit = map['unit'];
          map['split_units'] = unit is String && legacySplitsUnit(unit) ? 1 : 0;
        }
        goals.add(Goal.fromMap(map));
      }
      for (final item in actionsJson) {
        actions.add(
          DailyAction.fromMap(Map<String, Object?>.from(item as Map)),
        );
      }
    } on Object {
      throw const FormatException('The backup contains invalid entries.');
    }
    final goalIds = goals.map((goal) => goal.id).toSet();
    for (final action in actions) {
      if (!goalIds.contains(action.goalId)) {
        throw const FormatException(
          'The backup contains actions for unknown goals.',
        );
      }
    }

    if (goalIds.length != goals.length ||
        actions.map((a) => a.id).toSet().length != actions.length) {
      throw const FormatException(
        'The backup contains duplicate goals or actions. Nothing was imported.',
      );
    }
    final recoveryRows = <Map<String, Object?>>[];
    final adjustmentRows = <Map<String, Object?>>[];
    try {
      for (final raw in (decoded['recoveryArchive'] as List? ?? const [])) {
        final row = Map<String, Object?>.from(raw as Map);
        final payload = row['payload'] as String;
        jsonDecode(payload);
        recoveryRows.add({
          'saved_at': row['saved_at'] as String,
          'payload': payload,
        });
      }
      for (final raw in (decoded['progressAdjustments'] as List? ?? const [])) {
        final row = Map<String, Object?>.from(raw as Map);
        if (!goalIds.contains(row['goal_id']) || row['new_value'] is! num) {
          throw const FormatException();
        }
        adjustmentRows.add({
          'goal_id': row['goal_id'],
          'previous_value': row['previous_value'],
          'new_value': row['new_value'],
          'was_unverified': row['was_unverified'] ?? 0,
          'created_at': row['created_at'] as String,
        });
      }
    } catch (_) {
      throw const FormatException(
        'Invalid recovery or progress history. Nothing was imported.',
      );
    }
    final repository = _goalRepository;
    final actionRepository = _actionRepository;
    if (repository is! SqliteGoalRepository ||
        actionRepository is! SqliteDailyActionRepository) {
      throw StateError('Atomic import requires a SQLite repository.');
    }
    final database = await repository.database;
    final actionDatabase = await actionRepository.database;
    if (database.path != actionDatabase.path) {
      throw StateError('Backup repositories must use the same database.');
    }
    await database.transaction((txn) async {
      if (replaceAll) {
        await txn.delete('daily_actions');
        await txn.delete('progress_adjustments');
        await txn.delete('recovery_archive');
        await txn.delete('goals');
        await txn.delete('app_settings');
      }
      if (restoredPreferences != null) {
        await txn.insert('app_settings', {
          'key': BackupPreferences.pendingKey,
          'value': jsonEncode(restoredPreferences),
        }, conflictAlgorithm: ConflictAlgorithm.replace);
      }
      for (final goal in goals) {
        final changed = await txn.update(
          'goals',
          goal.toMap(),
          where: 'id = ?',
          whereArgs: [goal.id],
        );
        if (changed == 0) await txn.insert('goals', goal.toMap());
        await txn.delete(
          'daily_actions',
          where: 'goal_id = ?',
          whereArgs: [goal.id],
        );
        await txn.delete(
          'progress_adjustments',
          where: 'goal_id = ?',
          whereArgs: [goal.id],
        );
      }
      for (final action in actions) {
        final map = action.toMap();
        final goal = goals.firstWhere((g) => g.id == action.goalId);
        if (goal.type == GoalType.recurring &&
            RegExp(r'^.+-\d{4}-\d{2}-\d{2}$').hasMatch(action.id)) {
          map['id'] = '${action.id}-0';
        }
        await txn.insert('daily_actions', map);
      }
      for (final raw
          in (decoded as Map<String, Object?>)['planningSettings'] as List? ??
              const []) {
        final row = Map<String, Object?>.from(raw as Map);
        if (row['key'] == 'daily_minutes') {
          final minutes = int.tryParse(row['value'] as String? ?? '');
          if (minutes == null || minutes <= 0) {
            throw const FormatException('Invalid time budget');
          }
          await txn.rawInsert(
            'INSERT OR REPLACE INTO app_settings(key,value) VALUES(?,?)',
            ['daily_minutes', minutes.toString()],
          );
        }
        if (row['key'] == 'priority_scheduling') {
          final value = row['value'];
          if (value != '0' && value != '1') {
            throw const FormatException('Invalid priority scheduling setting');
          }
          await txn.rawInsert(
            'INSERT OR REPLACE INTO app_settings(key,value) VALUES(?,?)',
            ['priority_scheduling', value],
          );
        }
      }
      for (final row in adjustmentRows) {
        await txn.insert('progress_adjustments', row);
      }
      for (final row in recoveryRows) {
        final found = await txn.query(
          'recovery_archive',
          where: 'payload = ?',
          whereArgs: [row['payload']],
          limit: 1,
        );
        if (found.isEmpty) await txn.insert('recovery_archive', row);
      }
    });
    bool pending = false;
    if (restoredPreferences != null) {
      try {
        await BackupPreferences.replay(database);
      } catch (_) {
        pending = true;
      }
    }
    return BackupImportResult(
      preferencesPending: pending,
      goalsImported: goals.length,
      actionsImported: actions.length,
    );
  }
}
