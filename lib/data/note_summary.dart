import 'package:drift/drift.dart';

typedef NoteQuery = ({
  int? habitId,
  bool protectStorage,
  String keyword,
  int? filterHabitId,
  int limit,
  String visibilityRevision,
});

NoteQuery noteQuery({
  int? habitId,
  bool protectStorage = true,
  String keyword = '',
  int? filterHabitId,
  int limit = 51,
  String visibilityRevision = '',
}) => (
  habitId: habitId,
  protectStorage: protectStorage,
  keyword: keyword,
  filterHabitId: filterHabitId,
  limit: limit,
  visibilityRevision: visibilityRevision,
);

class SummaryNote {
  SummaryNote(QueryRow row)
    : id = row.read<int>('id'),
      habitId = row.read<int>('habit_id'),
      name = row.read<String>('name'),
      emoji = row.read<String>('emoji'),
      dayKey = row.read<String>('day_key'),
      body = row.read<String>('body'),
      archived = row.read<int>('archived') != 0,
      stored = row.read<int>('stored') != 0;
  final int id, habitId;
  final String name, emoji, dayKey, body;
  final bool archived, stored;
}

class NoteHabit {
  NoteHabit(QueryRow row)
    : id = row.read<int>('habit_id'),
      name = row.read<String>('name'),
      emoji = row.read<String>('emoji');
  final int id;
  final String name, emoji;
}

/// Notes and filter options share this exact SQL boundary. Unlocking a storage
/// session never weakens the global rule. A single-habit route is scoped by UI.
String noteScope(NoteQuery query) {
  if (query.habitId != null) return 'h.id = ?';
  return r'''NOT EXISTS (SELECT 1 FROM json_each(
    CASE WHEN json_valid(p.ui_prefs) THEN p.ui_prefs ELSE '{}' END,
    '$.excludedGlobalNotes') e WHERE e.value = h.habit_uuid)''' +
      (query.protectStorage ? ' AND NOT $storageMembershipSql' : '');
}

const storageMembershipSql = r'''EXISTS (SELECT 1 FROM json_each(
  CASE WHEN json_valid(p.home_storage_order) THEN p.home_storage_order ELSE '[]' END
  ) s WHERE s.value = h.habit_uuid)''';

List<Variable> noteScopeVariables(NoteQuery query) => [
  if (query.habitId != null) Variable<int>(query.habitId!),
];
const noteJoin =
    'FROM habit_notes n JOIN habits h ON h.id=n.habit_id LEFT JOIN preferences p ON p.id=1';
