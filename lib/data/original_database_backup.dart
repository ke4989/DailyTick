import 'dart:io';
import 'dart:typed_data';

import 'package:habitdone/data/local_backup.dart';
import 'package:sqlite3/sqlite3.dart';

/// A private temporary copy is opened read-only, never through Drift migrations.
Future<Map<String, List<Map<String, Object?>>>> readOriginalDatabase(
  Uint8List bytes,
) async {
  if (bytes.length < 100 ||
      String.fromCharCodes(bytes.take(16)) != 'SQLite format 3\u0000') {
    throw const BackupFormatException('快照不是有效的 SQLite 数据库');
  }
  // A lone WAL-mode main file cannot establish which committed pages are missing.
  if (bytes[18] != 1 || bytes[19] != 1) {
    throw const BackupFormatException('快照处于 WAL 模式，单独的主文件不能保证完整，请先在原应用完成检查点备份');
  }
  final directory = await Directory.systemTemp.createTemp(
    'dailytick-original-',
  );
  final file = File('${directory.path}/source.sqlite');
  Database? db;
  try {
    await file.writeAsBytes(bytes, flush: true);
    db = sqlite3.open(
      '${file.uri}?mode=ro&immutable=1',
      mode: OpenMode.readOnly,
      uri: true,
    );
    db.execute('PRAGMA query_only = ON');
    db.execute('PRAGMA trusted_schema = OFF');
    if (db.select('PRAGMA user_version').single.values.single != 4 ||
        db
                .select('PRAGMA integrity_check')
                .map((r) => r.values.single)
                .toList()
                .join() !=
            'ok' ||
        db.select('PRAGMA foreign_key_check').isNotEmpty) {
      throw const BackupFormatException('快照版本不支持或数据库完整性检查未通过');
    }
    const queries = <String, String>{
      'habits': '''SELECT id, title, des, icon, bg_color AS bgColor, completion_per_day AS completionPerDay,
        start_at AS startAt, end_at AS endAt, created_at AS createdAt, archived, habit_group_id AS habitGroupId,
        enable_goal AS enableGoal, goal_interval AS goalInterval, goal_times AS goalTimes, sort
        FROM habits_table ORDER BY sort, id''',
      'checks': '''SELECT id, habit_id AS habitId, punch_in_date AS punchInDate,
        number_of_completed AS numberOfCompleted, completion_per_day AS completionPerDay
        FROM habit_checks_table ORDER BY id''',
      'groups':
          'SELECT id, title, sort FROM habit_group_table ORDER BY sort, id',
      'notes': '''SELECT id, habit_check_id AS habitCheckId, habit_id AS habitId, note, mood
        FROM habit_check_note_table ORDER BY id''',
    };
    const tables = [
      'habits_table',
      'habit_checks_table',
      'habit_group_table',
      'habit_check_note_table',
    ];
    final actual = db
        .select("SELECT name FROM sqlite_master WHERE type = 'table'")
        .map((r) => r['name'])
        .toSet();
    if (!actual.containsAll(tables)) {
      throw const BackupFormatException('快照缺少已确认的原应用数据表');
    }
    for (final table in tables) {
      if ((db.select('SELECT COUNT(*) AS n FROM $table').single['n'] as int) >
          500000) {
        throw const BackupFormatException('快照记录数超过当前导入限制');
      }
    }
    return {
      for (final entry in queries.entries)
        entry.key: [
          for (final row in db.select(entry.value))
            Map<String, Object?>.from(row),
        ],
    };
  } on SqliteException {
    throw const BackupFormatException('快照表结构或数据库读取失败');
  } finally {
    db?.close();
    if (await file.exists()) await file.delete();
    await directory.delete();
  }
}
