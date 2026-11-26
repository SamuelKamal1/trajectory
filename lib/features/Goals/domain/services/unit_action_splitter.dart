import 'package:sqflite/sqflite.dart';

/// Only explicitly recognized countable units. Distance/time/custom units stay intact.
bool isCountableUnit(String unit) => const {
  'page',
  'pages',
  'صفحة',
  'صفحات',
  'سؤال',
  'أسئلة',
  'اسئلة',
  'question',
  'questions',
  'درس',
  'دروس',
  'lesson',
  'lessons',
  'تمرين',
  'تمارين',
  'exercise',
  'exercises',
  'فصل',
  'فصول',
  'chapter',
  'chapters',
  'كلمة',
  'كلمات',
  'word',
  'words',
}.contains(unit.trim().toLowerCase());

/// Inserts a regenerated plan row. Completed and skipped rows keep their
/// deterministic ids, so when one of them owns [row]'s id the regenerated
/// row takes a '/rN' suffix instead of being silently ignored. A live
/// planned/missed row with the same id is a genuine duplicate and is left
/// alone. Returns true when a row was inserted.
Future<bool> insertRegeneratedAction(
  DatabaseExecutor db,
  Map<String, Object?> row,
) async {
  final existing = await db.query(
    'daily_actions',
    columns: ['status'],
    where: 'id = ?',
    whereArgs: [row['id']],
    limit: 1,
  );
  if (existing.isEmpty) {
    await db.insert('daily_actions', row);
    return true;
  }
  final status = existing.single['status'] as String?;
  if (status != 'completed' && status != 'skipped') return false;
  var suffix = 1;
  String id;
  do {
    id = '${row['id']}/r${suffix++}';
  } while ((await db.query(
    'daily_actions',
    columns: ['id'],
    where: 'id = ?',
    whereArgs: [id],
    limit: 1,
  )).isNotEmpty);
  await db.insert('daily_actions', {...row, 'id': id});
  return true;
}

Future<void> splitPendingUnitActions(DatabaseExecutor db) async {
  final rows = await db.rawQuery(
    "SELECT a.* FROM daily_actions a JOIN goals g ON g.id=a.goal_id WHERE g.type='quantity' AND a.status IN ('planned','missed') AND a.completed_value=0 AND a.planned_value>1 AND a.action_date>=?",
    [
      DateTime.utc(
        DateTime.now().year,
        DateTime.now().month,
        DateTime.now().day,
      ).toIso8601String(),
    ],
  );
  for (final row in rows) {
    if (!isCountableUnit(row['unit'] as String)) continue;
    final cents = ((row['planned_value'] as num).toDouble() * 100).round();
    // Keep the original id for the first unit: generating an old aggregate cannot duplicate it.
    await db.update(
      'daily_actions',
      {'planned_value': 1.0},
      where: 'id=?',
      whereArgs: [row['id']],
    );
    var left = cents - 100;
    var slot = 1;
    while (left > 0) {
      final value = left >= 100 ? 100 : left;
      await db.insert('daily_actions', {
        ...row,
        'id': '${row['id']}/unit-$slot',
        'planned_value': value / 100,
      }, conflictAlgorithm: ConflictAlgorithm.ignore);
      left -= value;
      slot++;
    }
  }
}
