import 'package:habitdone/data/local_backup.dart';
import 'package:habitdone/data/original_backup_timezone.dart';

class OriginalImport {
  const OriginalImport({
    required this.backup,
    required this.warnings,
    required this.kind,
  });
  final LocalBackup backup;
  final List<String> warnings;
  final String kind;
  int get cumulativeCount => backup.checks.fold(0, (n, r) => n + r.count);
  int get zeroRows => backup.checks.where((r) => r.count == 0).length;
}

/// Both confirmed source containers share this mapping after column renaming.
/// Calendar check dates always come from punchInDate, independent of timezone.
Future<OriginalImport> mapOriginalRows({
  required Map<String, List<Map<String, Object?>>> rows,
  required bool timestampsInSeconds,
  required OriginalImportTimeZone timeZone,
}) async {
  final warnings = <String>[
    '备份没有可验证的安装来源标识。可能匹配的习惯默认新建副本，重复导入可能产生重复习惯；需要合并时请自行选择目标。',
    '原应用的状态、提醒、历史完成时间、历史每日目标、原排序、小记心情及分类图标配色未迁移。',
  ];
  if (!timestampsInSeconds) {
    warnings.add('手动导出的 .hd 不包含分类定义和小记，不能用它判断原应用中没有这些数据。');
  }
  if (timestampsInSeconds) {
    warnings.add('已校验快照结构和数据关系；原应用直接复制数据库的备份方式无法证明最新记录均已写入该快照。');
  }
  DateTime timestamp(Object? value) {
    final n = _int(value);
    final ms = timestampsInSeconds ? n * 1000 : n;
    if (ms < 0 || ms > 4133980800000) {
      throw const BackupFormatException('原应用时间戳超出支持范围');
    }
    return DateTime.fromMillisecondsSinceEpoch(ms, isUtc: true);
  }

  String calendar(Object? value) =>
      _dateKey(timeZone.calendarDate(timestamp(value)));
  final categories = <BackupCategory>[
    for (final r in rows['groups']!)
      BackupCategory(
        id: _int(r['id']),
        name: _text(r['title']),
        sortOrder: r['sort'] == null ? 0 : _int(r['sort']),
      ),
  ];
  final sourceChecks = rows['checks']!;
  final byCheckId = <int, Map<String, Object?>>{};
  for (final r in sourceChecks) {
    if (byCheckId.containsKey(_int(r['id']))) {
      throw const BackupFormatException('原应用打卡标识重复');
    }
    byCheckId[_int(r['id'])] = r;
  }
  final sourceHabits = rows['habits']!;
  final emptyNames = sourceHabits
      .where((r) => (r['title'] as String?)?.trim().isEmpty == true)
      .length;
  if (emptyNames > 0) warnings.add('$emptyNames 个习惯在原快照中的名称为空，按原值保留。');
  final habits = <BackupHabit>[];
  for (final r in sourceHabits) {
    final id = _int(r['id']);
    final created = timestamp(r['createdAt']);
    final name = _text(r['title']);
    final target = _int(r['completionPerDay']);
    final color = r['bgColor'];
    if (color is! String || !RegExp(r'^#[0-9a-fA-F]{6}$').hasMatch(color)) {
      throw const BackupFormatException('原应用颜色格式尚未验证');
    }
    final interval = r['goalInterval'];
    final enabled = _bool(r['enableGoal']);
    if (enabled && !const ['Daily', 'Weekly', 'Monthly'].contains(interval)) {
      throw const BackupFormatException('原应用包含尚未验证的周期目标');
    }
    // Original bounds are 1 / 7 / 31, but complete period semantics have not
    // been established. Preserve the source target in the preview; do not
    // silently enable a DailyTick completed-days rule in its place.
    if (enabled && interval != 'Daily') {
      warnings.add(
        '「$name」原目标：$interval ${_int(r['goalTimes'])}；周期统计口径尚未完整验证，导入后请在编辑中设置周期目标。',
      );
    }
    final group = r['habitGroupId'];
    if (!timestampsInSeconds && group != null) {
      throw const BackupFormatException('手动导出缺少所引用的分类定义，请使用 WebDAV 快照');
    }
    // Source IDs are local integers, not a verified cross-installation identity.
    // DailyTick allocates its own UUID only when the selected plan inserts a row.
    habits.add(
      BackupHabit(
        id: id,
        name: name,
        description: r['des'] == null ? null : _text(r['des']),
        emoji: _text(r['icon']),
        color: int.parse(color.substring(1), radix: 16),
        dailyTarget: target,
        periodKind: '',
        periodTarget: 0,
        categoryId: group == null ? null : _int(group),
        startDay: calendar(r['startAt']),
        endDay: r['endAt'] == null ? null : calendar(r['endAt']),
        archived: r['archived'] == null ? false : _bool(r['archived']),
        createdAt: created.toIso8601String(),
      ),
    );
  }
  final checks = <BackupCheck>[];
  var historicalDifferences = 0;
  final targets = {for (final h in habits) h.id: h.dailyTarget};
  for (final r in sourceChecks) {
    final id = _int(r['habitId']);
    if (!targets.containsKey(id)) {
      throw const BackupFormatException('原应用打卡引用了不存在的习惯');
    }
    if (_int(r['completionPerDay']) < 1) {
      throw const BackupFormatException('原应用历史每日目标无效');
    }
    if (_int(r['completionPerDay']) != targets[id]) historicalDifferences++;
    checks.add(
      BackupCheck(
        habitId: id,
        dayKey: _punchDay(r['punchInDate']),
        count: _int(r['numberOfCompleted']),
      ),
    );
  }
  if (historicalDifferences > 0) {
    warnings.add('$historicalDifferences 条打卡的历史每日目标不同；次数保留，达标情况按导入后的当前目标计算。');
  }
  final notes = <BackupNote>[];
  final noteIds = <int>{};
  var blankNotes = 0;
  for (final r in rows['notes']!) {
    if (!noteIds.add(_int(r['id']))) {
      throw const BackupFormatException('原应用小记标识重复');
    }
    final check = byCheckId[_int(r['habitCheckId'])];
    final habitId = _int(r['habitId']);
    if (check == null ||
        check['habitId'] != habitId ||
        !targets.containsKey(habitId)) {
      throw const BackupFormatException('原应用小记与打卡的关联不一致');
    }
    final body = r['note'] == null ? '' : _text(r['note']);
    if (body.trim().isEmpty) {
      blankNotes++;
      continue;
    }
    notes.add(
      BackupNote(
        habitId: habitId,
        dayKey: _punchDay(check['punchInDate']),
        body: body,
      ),
    );
  }
  if (blankNotes > 0) warnings.add('$blankNotes 条无文字小记未导入；仅心情的记录目前无法表示。');
  final backup = LocalBackup(
    requiresHabitConfirmation: true,
    weekStart: DateTime.monday,
    showCheckNumbers: true,
    cardOrder: '',
    categories: categories,
    habits: habits,
    checks: checks,
    notes: notes,
  );
  backup.validate();
  return OriginalImport(
    backup: backup,
    warnings: warnings,
    kind: timestampsInSeconds ? 'WebDAV SQLite 快照' : '手动 JSON 备份',
  );
}

int _int(Object? value) {
  if (value is! int) throw const BackupFormatException('原应用数字字段无效');
  return value;
}

String _text(Object? value) {
  if (value is! String) throw const BackupFormatException('原应用文字字段无效');
  return value;
}

bool _bool(Object? value) {
  if (value == true || value == 1) return true;
  if (value == false || value == 0) return false;
  throw const BackupFormatException('原应用开关字段无效');
}

String _punchDay(Object? value) {
  final raw = _int(value).toString();
  if (!RegExp(r'^\d{8}$').hasMatch(raw)) {
    throw const BackupFormatException('原应用打卡日期无效');
  }
  final year = int.parse(raw.substring(0, 4));
  final month = int.parse(raw.substring(4, 6));
  final day = int.parse(raw.substring(6));
  final date = DateTime.utc(year, month, day);
  if (date.year != year || date.month != month || date.day != day) {
    throw const BackupFormatException('原应用打卡日期无效');
  }
  return _dateKey(date);
}

String _dateKey(DateTime date) =>
    '${date.year.toString().padLeft(4, '0')}-${date.month.toString().padLeft(2, '0')}-${date.day.toString().padLeft(2, '0')}';
