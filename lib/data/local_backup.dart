import 'dart:convert';

/// This app's own backup. It is not the original `.hd` format.
const localBackupFormat = 'dailytick-backup';
const legacyBackupFormat = 'habit-local-backup';
const acceptedBackupFormats = {localBackupFormat, legacyBackupFormat};
const backupNamePrefix = 'dailytick-backup';

bool isAcceptedBackupFormat(Object? value) {
  return value is String && acceptedBackupFormats.contains(value);
}

final standardBackupName = RegExp(
  '^$backupNamePrefix-(\\d{4})(\\d{2})(\\d{2})-(\\d{2})(\\d{2})(?:-\\d+)?\\.json\$',
);

bool isStandardBackupName(String name) => standardBackupName.hasMatch(name);
const localBackupVersion = 1;

class LocalBackup {
  const LocalBackup({
    required this.weekStart,
    required this.showCheckNumbers,
    required this.cardOrder,
    required this.categories,
    required this.habits,
    required this.checks,
    required this.notes,
    this.requiresHabitConfirmation = false,
    this.homeHabitOrder = const [],
    this.homeStorageOrder = const [],
    this.unifiedDetailCardOrder = true,
  });

  /// Original integer IDs and timestamps are only hints, never trusted identity.
  final bool requiresHabitConfirmation;
  final int weekStart;
  final bool showCheckNumbers;
  final String cardOrder;
  final bool unifiedDetailCardOrder;
  final List<String> homeHabitOrder;
  final List<String> homeStorageOrder;
  final List<BackupCategory> categories;
  final List<BackupHabit> habits;
  final List<BackupCheck> checks;
  final List<BackupNote> notes;

  int get habitCount => habits.length;
  int get checkCount => checks.length;
  int get noteCount => notes.length;
  int get categoryCount => categories.length;

  Map<String, Object?> toJson() {
    return {
      'format': localBackupFormat,
      'version': localBackupVersion,
      if (requiresHabitConfirmation) 'habitIdentity': 'confirm-original',
      'preferences': {
        'weekStart': weekStart,
        'showCheckNumbers': showCheckNumbers,
        'cardOrder': cardOrder,
        if (!unifiedDetailCardOrder) 'unifiedDetailCardOrder': false,
        if (homeHabitOrder.isNotEmpty) 'homeHabitOrder': homeHabitOrder,
        if (homeStorageOrder.isNotEmpty) 'homeStorageOrder': homeStorageOrder,
      },
      'categories': [
        for (final row in categories)
          {'id': row.id, 'name': row.name, 'sortOrder': row.sortOrder},
      ],
      'habits': [
        for (final row in habits)
          {
            'id': row.id,
            'name': row.name,
            'description': row.description,
            'emoji': row.emoji,
            'color': row.color,
            'dailyTarget': row.dailyTarget,
            'periodKind': row.periodKind,
            'periodTarget': row.periodTarget,
            'categoryId': row.categoryId,
            'startDay': row.startDay,
            'endDay': row.endDay,
            'archived': row.archived,
            'createdAt': row.createdAt,
            'uuid': row.uuid,
            if (row.detailCardOrder != null)
              'detailCardOrder': row.detailCardOrder,
            if (!row.showInGlobalNotes) 'showInGlobalNotes': false,
          },
      ],
      'checks': [
        for (final row in checks)
          {'habitId': row.habitId, 'dayKey': row.dayKey, 'count': row.count},
      ],
      'notes': [
        for (final row in notes)
          {'habitId': row.habitId, 'dayKey': row.dayKey, 'body': row.body},
      ],
    };
  }

  String encode() => jsonEncode(toJson());

  static LocalBackup decode(String source) {
    final Object? parsed;
    try {
      parsed = jsonDecode(source);
    } on FormatException {
      throw const BackupFormatException('备份不是有效的 JSON');
    }
    if (parsed is! Map) {
      throw const BackupFormatException('备份格式不正确');
    }
    final json = parsed.cast<String, Object?>();
    if (!isAcceptedBackupFormat(json['format']) ||
        json['version'] != localBackupVersion) {
      throw const BackupFormatException('这不是本应用的备份');
    }
    if (json['habitIdentity'] != null &&
        json['habitIdentity'] != 'confirm-original') {
      throw const BackupFormatException('不支持这个习惯身份确认规则');
    }
    final preferences = _map(json['preferences'], '偏好');
    final weekStart = _int(preferences['weekStart'], '一周开始日');
    if (weekStart < DateTime.monday || weekStart > DateTime.sunday) {
      throw const BackupFormatException('一周开始日无效');
    }
    final categories = [
      for (final row in _list(json['categories'], '分类'))
        BackupCategory(
          id: _int(_map(row, '分类')['id'], '分类'),
          name: _text(_map(row, '分类')['name'], '分类'),
          sortOrder: _int(_map(row, '分类')['sortOrder'], '分类'),
        ),
    ];
    final habits = [
      for (final row in _list(json['habits'], '习惯'))
        BackupHabit(
          id: _int(_map(row, '习惯')['id'], '习惯'),
          name: _text(_map(row, '习惯')['name'], '习惯'),
          description: _map(row, '习惯')['description'] == null
              ? null
              : _text(_map(row, '习惯')['description'], '习惯描述'),
          emoji: _text(_map(row, '习惯')['emoji'], '习惯'),
          color: _int(_map(row, '习惯')['color'], '习惯'),
          dailyTarget: _int(_map(row, '习惯')['dailyTarget'], '习惯'),
          periodKind: _text(_map(row, '习惯')['periodKind'], '习惯'),
          periodTarget: _int(_map(row, '习惯')['periodTarget'], '习惯'),
          categoryId: _map(row, '习惯')['categoryId'] == null
              ? null
              : _int(_map(row, '习惯')['categoryId'], '习惯'),
          startDay: _text(_map(row, '习惯')['startDay'], '习惯'),
          endDay: _map(row, '习惯')['endDay'] == null
              ? null
              : _text(_map(row, '习惯')['endDay'], '习惯'),
          archived: _map(row, '习惯')['archived'] == true,
          createdAt: _text(_map(row, '习惯')['createdAt'], '习惯'),
          showInGlobalNotes: _map(row, '习惯')['showInGlobalNotes'] != false,
          detailCardOrder: _map(row, '习惯')['detailCardOrder'] == null
              ? null
              : _text(_map(row, '习惯')['detailCardOrder'], '详情卡片排序'),
          uuid: _map(row, '习惯')['uuid'] == null
              ? null
              : _text(_map(row, '习惯')['uuid'], '习惯'),
        ),
    ];
    final checks = [
      for (final row in _list(json['checks'], '打卡'))
        BackupCheck(
          habitId: _int(_map(row, '打卡')['habitId'], '打卡'),
          dayKey: _text(_map(row, '打卡')['dayKey'], '打卡'),
          count: _int(_map(row, '打卡')['count'], '打卡'),
        ),
    ];
    final notes = [
      for (final row in _list(json['notes'], '小记'))
        BackupNote(
          habitId: _int(_map(row, '小记')['habitId'], '小记'),
          dayKey: _text(_map(row, '小记')['dayKey'], '小记'),
          body: _text(_map(row, '小记')['body'], '小记'),
        ),
    ];
    final backup = LocalBackup(
      requiresHabitConfirmation: json['habitIdentity'] == 'confirm-original',
      weekStart: weekStart,
      showCheckNumbers: preferences['showCheckNumbers'] == true,
      cardOrder: _text(preferences['cardOrder'], '偏好'),
      unifiedDetailCardOrder: preferences['unifiedDetailCardOrder'] != false,
      homeHabitOrder: preferences['homeHabitOrder'] == null
          ? const []
          : [
              for (final id in _list(preferences['homeHabitOrder'], '首页排序'))
                _text(id, '首页排序'),
            ],
      homeStorageOrder: preferences['homeStorageOrder'] == null
          ? const []
          : [
              for (final id in _list(preferences['homeStorageOrder'], '收纳排序'))
                _text(id, '收纳排序'),
            ],
      categories: categories,
      habits: habits,
      checks: checks,
      notes: notes,
    );
    backup.validate();
    return backup;
  }

  void validate() {
    final categoryIds = <int>{};
    for (final row in categories) {
      if (row.name.trim().isEmpty || !categoryIds.add(row.id)) {
        throw const BackupFormatException('分类数据无效');
      }
    }
    final habitIds = <int>{};
    final uuids = <String>{};
    const periods = {'', 'week', 'month'};
    for (final row in habits) {
      // Original databases may contain empty titles; preserve the stored value.
      if (row.dailyTarget < 1 ||
          !periods.contains(row.periodKind) ||
          (row.categoryId != null && !categoryIds.contains(row.categoryId)) ||
          !_dayKey(row.startDay) ||
          (row.endDay != null && !_dayKey(row.endDay!)) ||
          DateTime.tryParse(row.createdAt) == null ||
          !habitIds.add(row.id) ||
          (row.uuid != null && (row.uuid!.isEmpty || !uuids.add(row.uuid!)))) {
        throw const BackupFormatException('习惯数据无效');
      }
    }
    final seenChecks = <String>{};
    for (final row in checks) {
      final key = '${row.habitId}/${row.dayKey}';
      if (!habitIds.contains(row.habitId) ||
          !_dayKey(row.dayKey) ||
          row.count < 0 ||
          !seenChecks.add(key)) {
        throw const BackupFormatException('打卡数据无效');
      }
    }
    for (final row in notes) {
      if (!habitIds.contains(row.habitId) ||
          !_dayKey(row.dayKey) ||
          row.body.trim().isEmpty) {
        throw const BackupFormatException('小记数据无效');
      }
    }
  }
}

class BackupCategory {
  const BackupCategory({
    required this.id,
    required this.name,
    required this.sortOrder,
  });

  final int id;
  final String name;
  final int sortOrder;
}

class BackupHabit {
  const BackupHabit({
    required this.id,
    required this.name,
    this.description,
    required this.emoji,
    required this.color,
    required this.dailyTarget,
    required this.periodKind,
    required this.periodTarget,
    required this.categoryId,
    required this.startDay,
    required this.endDay,
    this.archived = false,
    required this.createdAt,
    this.uuid,
    this.detailCardOrder,
    this.showInGlobalNotes = true,
  });

  final int id;
  final String name;
  final String? description;
  final String emoji;
  final int color;
  final int dailyTarget;
  final String periodKind;
  final int periodTarget;
  final int? categoryId;
  final String startDay;
  final String? endDay;
  final bool archived;
  final String createdAt;
  final String? uuid;
  final String? detailCardOrder;
  final bool showInGlobalNotes;
}

String backupStamp(DateTime time) {
  String two(int value) => value.toString().padLeft(2, '0');
  return '${time.year}${two(time.month)}${two(time.day)}-${two(time.hour)}${two(time.minute)}';
}

String backupFileName(String stamp, int sequence) {
  final suffix = sequence <= 1 ? '' : '-$sequence';
  return '$backupNamePrefix-$stamp$suffix.json';
}

/// Suggests a name and only advances after a save, so a cancelled dialog
/// does not skip a name and a second save in the same minute does not reuse it.
class BackupNameSequence {
  String? _stamp;
  int _saved = 0;

  String next(DateTime time) {
    final stamp = backupStamp(time);
    final sequence = _stamp == stamp ? _saved + 1 : 1;
    return backupFileName(stamp, sequence);
  }

  void commit(DateTime time) {
    final stamp = backupStamp(time);
    if (_stamp == stamp) {
      _saved += 1;
    } else {
      _stamp = stamp;
      _saved = 1;
    }
  }
}

class BackupCheck {
  const BackupCheck({
    required this.habitId,
    required this.dayKey,
    required this.count,
  });

  final int habitId;
  final String dayKey;
  final int count;
}

class BackupNote {
  const BackupNote({
    required this.habitId,
    required this.dayKey,
    required this.body,
  });

  final int habitId;
  final String dayKey;
  final String body;
}

class BackupFormatException implements Exception {
  const BackupFormatException(this.message);
  final String message;
  @override
  String toString() => message;
}

Map<String, Object?> _map(Object? value, String label) {
  if (value is Map) {
    return value.cast<String, Object?>();
  }
  throw BackupFormatException('$label格式不正确');
}

List<Object?> _list(Object? value, String label) {
  if (value is List) {
    return value;
  }
  throw BackupFormatException('$label格式不正确');
}

int _int(Object? value, String label) {
  if (value is int) {
    return value;
  }
  throw BackupFormatException('$label格式不正确');
}

String _text(Object? value, String label) {
  if (value is String) {
    return value;
  }
  throw BackupFormatException('$label格式不正确');
}

bool _dayKey(String value) {
  final match = RegExp(r'^(\d{4})-(\d{2})-(\d{2})$').firstMatch(value);
  if (match == null) {
    return false;
  }
  final year = int.parse(match.group(1)!);
  final month = int.parse(match.group(2)!);
  final day = int.parse(match.group(3)!);
  final date = DateTime(year, month, day);
  return date.year == year && date.month == month && date.day == day;
}
