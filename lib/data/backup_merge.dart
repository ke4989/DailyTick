import 'package:habitdone/data/local_backup.dart';
import 'package:habitdone/domain/habit_uuid.dart';

class MergeCategory {
  const MergeCategory({required this.id, required this.name});

  final int id;
  final String name;
}

class MergeCheck {
  const MergeCheck({required this.habitId, required this.dayKey, required this.count});

  final int habitId;
  final String dayKey;
  final int count;
}

class MergeNote {
  const MergeNote({required this.habitId, required this.dayKey, required this.body});

  final int habitId;
  final String dayKey;
  final String body;
}

class LocalHabitSnapshot {
  const LocalHabitSnapshot({
    required this.id,
    required this.uuid,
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
    required this.archived,
    required this.createdAt,
    this.categoryName,
  });

  final int id;
  final String? uuid;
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
  final String? categoryName;
}

enum ConflictReason { uuid, identity, occupiedId, unverifiedOriginal }

enum HabitAction { skip, copy, merge }

HabitAction defaultConflictAction(HabitConflict conflict) =>
    conflict.reason == ConflictReason.unverifiedOriginal ? HabitAction.copy : HabitAction.skip;

enum NoteChoice { keepLocal, useBackup, keepBoth }

class NoteConflict {
  const NoteConflict({required this.dayKey, required this.localBodies, required this.backupBodies});

  final String dayKey;
  final List<String> localBodies;
  final List<String> backupBodies;
}

class AutoMerge {
  const AutoMerge({required this.backup, required this.local});

  final BackupHabit backup;
  final LocalHabitSnapshot local;
}

class HabitConflict {
  const HabitConflict({
    required this.backup,
    required this.occupant,
    required this.backupCheckDays,
    required this.occupantCheckDays,
    this.sameCreatedHint,
    this.reason = ConflictReason.occupiedId,
  });

  final BackupHabit backup;
  final LocalHabitSnapshot occupant;
  final int backupCheckDays;
  final int occupantCheckDays;
  final LocalHabitSnapshot? sameCreatedHint;
  final ConflictReason reason;
}

int? suggestedMergeTarget(HabitConflict conflict, Iterable<LocalHabitSnapshot> habits) {
  if (conflict.reason != ConflictReason.uuid) {
    return null;
  }
  for (final habit in habits) {
    if (habit.id == conflict.occupant.id) {
      return habit.id;
    }
  }
  return null;
}

class ImportChanged implements Exception {
  const ImportChanged();
}

class ImportAnalysis {
  const ImportAnalysis({
    required this.habits,
    required this.categories,
    required this.checks,
    required this.notes,
    required this.backup,
    required this.freshHabits,
    required this.autoMerges,
    required this.conflicts,
    required this.duplicates,
  });

  final List<LocalHabitSnapshot> habits;
  final List<MergeCategory> categories;
  final List<MergeCheck> checks;
  final List<MergeNote> notes;
  final LocalBackup backup;
  final List<BackupHabit> freshHabits;
  final List<AutoMerge> autoMerges;
  final List<HabitConflict> conflicts;
  final List<BackupHabit> duplicates;
}

class ImportSelection {
  const ImportSelection({required this.decisions, required this.stamp});

  final ImportDecisions decisions;
  final String stamp;
}

class ImportDecisions {
  const ImportDecisions({
    this.actions = const {},
    this.mergeTargets = const {},
    this.noteChoices = const {},
  });

  final Map<int, HabitAction> actions;
  final Map<int, int> mergeTargets;
  final Map<String, NoteChoice> noteChoices;
}

class PlannedInsert {
  const PlannedInsert({
    required this.source,
    required this.reuseBackupId,
    required this.uuid,
  });

  final BackupHabit source;
  final bool reuseBackupId;
  final String uuid;
}

class PlannedDateUpdate {
  const PlannedDateUpdate({
    required this.habitId,
    required this.startDay,
    required this.endDay,
    this.description,
  });

  final String? description;
  final int habitId;
  final String startDay;
  final String? endDay;
}

class PlannedCheckWrite {
  const PlannedCheckWrite({
    required this.dayKey,
    required this.count,
    required this.isInsert,
    this.localHabitId,
    this.backupHabitId,
  });

  final int? localHabitId;
  final int? backupHabitId;
  final String dayKey;
  final int count;
  final bool isInsert;
}

class PlannedNoteWrite {
  const PlannedNoteWrite({
    required this.dayKey,
    required this.bodies,
    required this.replace,
    this.localHabitId,
    this.backupHabitId,
  });

  final int? localHabitId;
  final int? backupHabitId;
  final String dayKey;
  final List<String> bodies;
  final bool replace;
}

class ImportPlan {
  const ImportPlan({
    required this.categoriesToCreate,
    required this.existingCategoryIds,
    required this.inserts,
    required this.dateUpdates,
    required this.checks,
    required this.notes,
    required this.freshHabits,
    required this.copiedHabits,
    required this.mergedHabits,
    required this.skippedHabits,
    required this.noteConflictDays,
    required this.notesKeptLocal,
  });

  final List<BackupCategory> categoriesToCreate;
  final Map<int, int> existingCategoryIds;
  final List<PlannedInsert> inserts;
  final List<PlannedDateUpdate> dateUpdates;
  final List<PlannedCheckWrite> checks;
  final List<PlannedNoteWrite> notes;
  final int freshHabits;
  final int copiedHabits;
  final int mergedHabits;
  final int skippedHabits;
  final int noteConflictDays;
  final int notesKeptLocal;

  int get insertedChecks => checks.where((row) => row.isInsert).length;
  int get raisedChecks => checks.where((row) => !row.isInsert).length;

  bool get writes =>
      inserts.isNotEmpty || dateUpdates.isNotEmpty || checks.isNotEmpty || notes.isNotEmpty;
}

class MergeEffect {
  const MergeEffect({
    required this.startDay,
    required this.endDay,
    required this.insertedChecks,
    required this.raisedChecks,
    required this.noteConflicts,
    required this.dailyTargetDiffers,
    required this.periodDiffers,
    required this.localDailyTarget,
  });

  final String startDay;
  final String? endDay;
  final int insertedChecks;
  final int raisedChecks;
  final List<NoteConflict> noteConflicts;
  final bool dailyTargetDiffers;
  final bool periodDiffers;
  final int localDailyTarget;
}

String noteChoiceKey(int backupHabitId, int localHabitId, String dayKey) {
  return '$backupHabitId|$localHabitId|$dayKey';
}

String createdStamp(String value) => DateTime.parse(value).toUtc().toIso8601String();

ImportAnalysis analyzeImport({
  required List<LocalHabitSnapshot> habits,
  required List<MergeCategory> categories,
  required List<MergeCheck> checks,
  required List<MergeNote> notes,
  required LocalBackup backup,
}) {
  final byId = {for (final row in habits) row.id: row};
  final fresh = <BackupHabit>[];
  final autos = <AutoMerge>[];
  final conflicts = <HabitConflict>[];
  final duplicates = <BackupHabit>[];
  for (final row in backup.habits) {
    if (backup.requiresHabitConfirmation) {
      final stamp = createdStamp(row.createdAt);
      LocalHabitSnapshot? candidate;
      for (final local in habits) {
        if (local.createdAt == stamp) {
          candidate = local;
          if (local.id == row.id) break;
        }
      }
      candidate ??= byId[row.id];
      if (candidate == null) {
        fresh.add(row);
      } else {
        conflicts.add(HabitConflict(
          backup: row,
          occupant: candidate,
          backupCheckDays: checksFor(backup.checks, row.id).length,
          occupantCheckDays: checksFor(checks, candidate.id).length,
          reason: ConflictReason.unverifiedOriginal,
        ));
      }
      continue;
    }
    final uuid = row.uuid;
    LocalHabitSnapshot? uuidHit;
    if (uuid != null && uuid.isNotEmpty) {
      for (final local in habits) {
        if (local.uuid == uuid) {
          uuidHit = local;
          break;
        }
      }
    }
    if (uuidHit != null) {
      _sameOrConflict(
        row: row,
        local: uuidHit,
        reason: ConflictReason.uuid,
        habits: habits,
        categories: categories,
        checks: checks,
        notes: notes,
        backup: backup,
        duplicates: duplicates,
        conflicts: conflicts,
      );
      continue;
    }
    if (uuid != null && uuid.isNotEmpty) {
      fresh.add(row);
      continue;
    }
    final idHit = byId[row.id];
    final stamp = createdStamp(row.createdAt);
    if (idHit == null) {
      fresh.add(row);
      continue;
    }
    if (idHit.name == row.name && idHit.createdAt == stamp) {
      _sameOrConflict(
        row: row,
        local: idHit,
        reason: ConflictReason.identity,
        habits: habits,
        categories: categories,
        checks: checks,
        notes: notes,
        backup: backup,
        duplicates: duplicates,
        conflicts: conflicts,
      );
      continue;
    }
    LocalHabitSnapshot? hint;
    for (final local in habits) {
      if (local.name == row.name && local.createdAt == stamp) {
        hint = local;
        break;
      }
    }
    conflicts.add(
      HabitConflict(
        backup: row,
        occupant: idHit,
        backupCheckDays: checksFor(backup.checks, row.id).length,
        occupantCheckDays: checksFor(checks, idHit.id).length,
        sameCreatedHint: hint,
      ),
    );
  }
  return ImportAnalysis(
    habits: habits,
    categories: categories,
    checks: checks,
    notes: notes,
    backup: backup,
    freshHabits: fresh,
    autoMerges: autos,
    conflicts: conflicts,
    duplicates: duplicates,
  );
}

void _sameOrConflict({
  required BackupHabit row,
  required LocalHabitSnapshot local,
  required ConflictReason reason,
  required List<LocalHabitSnapshot> habits,
  required List<MergeCategory> categories,
  required List<MergeCheck> checks,
  required List<MergeNote> notes,
  required LocalBackup backup,
  required List<BackupHabit> duplicates,
  required List<HabitConflict> conflicts,
}) {
  if (recordsMatch(local: local, backup: row, categories: categories, checks: checks, notes: notes, source: backup)) {
    duplicates.add(row);
    return;
  }
  conflicts.add(
    HabitConflict(
      backup: row,
      occupant: local,
      backupCheckDays: checksFor(backup.checks, row.id).length,
      occupantCheckDays: checksFor(checks, local.id).length,
      reason: reason,
    ),
  );
}

bool recordsMatch({
  required LocalHabitSnapshot local,
  required BackupHabit backup,
  required List<MergeCategory> categories,
  required List<MergeCheck> checks,
  required List<MergeNote> notes,
  required LocalBackup source,
}) {
  final backupCategory = backup.categoryId == null
      ? null
      : source.categories.where((row) => row.id == backup.categoryId).firstOrNull?.name;
  final localCategory = local.categoryName ??
      (local.categoryId == null ? null : categories.where((row) => row.id == local.categoryId).firstOrNull?.name);
  if ((local.description ?? '') != (backup.description ?? '') ||
      local.name != backup.name ||
      local.emoji != backup.emoji ||
      local.color != backup.color ||
      local.dailyTarget != backup.dailyTarget ||
      local.periodKind != backup.periodKind ||
      local.periodTarget != backup.periodTarget ||
      local.startDay != backup.startDay ||
      local.endDay != backup.endDay ||
      local.archived != backup.archived ||
      localCategory != backupCategory) {
    return false;
  }
  final localCounts = {
    for (final row in checks)
      if (row.habitId == local.id) row.dayKey: row.count,
  };
  final backupCounts = {
    for (final row in source.checks)
      if (row.habitId == backup.id) row.dayKey: row.count,
  };
  if (localCounts.length != backupCounts.length) {
    return false;
  }
  for (final entry in backupCounts.entries) {
    if (localCounts[entry.key] != entry.value) {
      return false;
    }
  }
  final localNotes = bodiesByDay(notes, local.id);
  final backupNotes = bodiesByDay(source.notes, backup.id);
  if (localNotes.length != backupNotes.length) {
    return false;
  }
  for (final entry in backupNotes.entries) {
    final other = localNotes[entry.key];
    if (other == null || !_sameBodies(other, entry.value)) {
      return false;
    }
  }
  return true;
}

bool _sameBodies(List<String> left, List<String> right) {
  return left.length == right.length && _covers(left, right) && _covers(right, left);
}

String importStamp(ImportAnalysis analysis) {
  final habits = [
    for (final row in analysis.habits)
      '${row.id}|${row.uuid}|${row.name}|${row.description}|${row.startDay}|${row.endDay}|${row.dailyTarget}|${row.archived}',
  ]..sort();
  final checks = [for (final row in analysis.checks) '${row.habitId}|${row.dayKey}|${row.count}']..sort();
  final notes = [for (final row in analysis.notes) '${row.habitId}|${row.dayKey}|${row.body}']..sort();
  return '${habits.join(';')}#${checks.join(';')}#${notes.join(';')}';
}

ImportPlan buildImportPlan(
  ImportAnalysis analysis,
  ImportDecisions decisions, {
  String Function()? createUuid,
}) {
  final uuidOf = createUuid ?? newHabitUuid;
  final usedUuids = {
    for (final habit in analysis.habits)
      if (habit.uuid != null && habit.uuid!.isNotEmpty) habit.uuid!,
  };
  String allocateUuid() {
    final value = uuidOf();
    if (usedUuids.add(value)) {
      return value;
    }
    final next = '$value-${usedUuids.length}';
    usedUuids.add(next);
    return next;
  }

  final inserts = <PlannedInsert>[];
  final updates = <PlannedDateUpdate>[];
  final checkWrites = <PlannedCheckWrite>[];
  final noteWrites = <PlannedNoteWrite>[];
  final neededCategories = <int>{};
  var copied = 0;
  var merged = 0;
  var skipped = 0;
  var conflicts = 0;
  var keptLocal = 0;

  void takeCategory(BackupHabit habit) {
    final id = habit.categoryId;
    if (id != null) {
      neededCategories.add(id);
    }
  }

  void addFresh(BackupHabit habit) {
    takeCategory(habit);
    final idTaken = analysis.habits.any((row) => row.id == habit.id) ||
        inserts.any((row) => row.reuseBackupId && row.source.id == habit.id);
    inserts.add(
      PlannedInsert(
        source: habit,
        reuseBackupId: !idTaken,
        uuid: habit.uuid != null && habit.uuid!.isNotEmpty && usedUuids.add(habit.uuid!)
            ? habit.uuid!
            : allocateUuid(),
      ),
    );
    checkWrites.addAll(
      checkPlan(
        localHabitId: null,
        backupHabitId: habit.id,
        localChecks: const [],
        backupChecks: analysis.backup.checks,
      ),
    );
    noteWrites.addAll(
      notesToImport(
        localHabitId: null,
        backupHabitId: habit.id,
        localNotes: const [],
        backupNotes: analysis.backup.notes,
      ),
    );
  }

  void addMerge(BackupHabit backupHabit, LocalHabitSnapshot local) {
    merged += 1;
    final span = mergedSpan(
      local: local,
      backup: backupHabit,
      days: [
        for (final row in analysis.checks)
          if (row.habitId == local.id) row.dayKey,
        for (final row in analysis.backup.checks)
          if (row.habitId == backupHabit.id) row.dayKey,
      ],
    );
    final fillDescription = (local.description ?? '').trim().isEmpty &&
        (backupHabit.description ?? '').trim().isNotEmpty;
    final description = fillDescription ? backupHabit.description : null;
    if (local.startDay != span.start || local.endDay != span.end || description != null) {
      updates.add(PlannedDateUpdate(
        habitId: local.id, startDay: span.start, endDay: span.end, description: description,
      ));
    }
    checkWrites.addAll(
      checkPlan(
        localHabitId: local.id,
        backupHabitId: null,
        localChecks: analysis.checks,
        backupChecks: [
          for (final row in analysis.backup.checks)
            if (row.habitId == backupHabit.id)
              MergeCheck(habitId: local.id, dayKey: row.dayKey, count: row.count),
        ],
      ),
    );
    final dayConflicts = noteConflictsBetween(
      localHabitId: local.id,
      backupHabitId: backupHabit.id,
      localNotes: analysis.notes,
      backupNotes: analysis.backup.notes,
    );
    conflicts += dayConflicts.length;
    final chosen = <String, NoteChoice>{
      for (final row in dayConflicts)
        row.dayKey: decisions.noteChoices[noteChoiceKey(backupHabit.id, local.id, row.dayKey)] ??
            NoteChoice.keepLocal,
    };
    for (final row in dayConflicts) {
      if (chosen[row.dayKey] == NoteChoice.keepLocal) {
        keptLocal += 1;
      }
    }
    noteWrites.addAll(
      notePlan(
        localHabitId: local.id,
        backupHabitId: null,
        localNotes: analysis.notes,
        backupNotes: [
          for (final row in analysis.backup.notes)
            if (row.habitId == backupHabit.id)
              MergeNote(habitId: local.id, dayKey: row.dayKey, body: row.body),
        ],
        choices: chosen,
      ),
    );
  }

  for (final habit in analysis.freshHabits) {
    addFresh(habit);
  }
  for (final row in analysis.autoMerges) {
    addMerge(row.backup, row.local);
  }
  for (final row in analysis.conflicts) {
    final action = decisions.actions[row.backup.id] ?? defaultConflictAction(row);
    if (action == HabitAction.copy) {
      copied += 1;
      takeCategory(row.backup);
      inserts.add(
        PlannedInsert(
          source: row.backup,
          reuseBackupId: false,
          uuid: allocateUuid(),
        ),
      );
      checkWrites.addAll(
        checkPlan(
          localHabitId: null,
          backupHabitId: row.backup.id,
          localChecks: const [],
          backupChecks: analysis.backup.checks,
        ),
      );
      noteWrites.addAll(
        notesToImport(
          localHabitId: null,
          backupHabitId: row.backup.id,
          localNotes: const [],
          backupNotes: analysis.backup.notes,
        ),
      );
    } else if (action == HabitAction.merge && decisions.mergeTargets[row.backup.id] != null) {
      final targetId = decisions.mergeTargets[row.backup.id]!;
      final target = analysis.habits.where((habit) => habit.id == targetId);
      if (target.isEmpty) {
        skipped += 1;
      } else {
        addMerge(row.backup, target.first);
      }
    } else {
      skipped += 1;
    }
  }

  final categoryIds = <int, int>{};
  final toCreate = <BackupCategory>[];
  for (final id in neededCategories) {
    final source = analysis.backup.categories.where((row) => row.id == id).first;
    final existing = analysis.categories.where((row) => row.name == source.name);
    if (existing.isNotEmpty) {
      categoryIds[id] = existing.first.id;
    } else {
      toCreate.add(source);
    }
  }

  return ImportPlan(
    categoriesToCreate: toCreate,
    existingCategoryIds: categoryIds,
    inserts: inserts,
    dateUpdates: updates,
    checks: checkWrites,
    notes: noteWrites,
    freshHabits: analysis.freshHabits.length,
    copiedHabits: copied,
    mergedHabits: merged,
    skippedHabits: skipped,
    noteConflictDays: conflicts,
    notesKeptLocal: keptLocal,
  );
}

MergeEffect previewMerge({
  required LocalHabitSnapshot local,
  required BackupHabit backup,
  required List<MergeCheck> localChecks,
  required List<BackupCheck> backupChecks,
  required List<MergeNote> localNotes,
  required List<BackupNote> backupNotes,
}) {
  final mappedChecks = [
    for (final row in backupChecks)
      if (row.habitId == backup.id) MergeCheck(habitId: local.id, dayKey: row.dayKey, count: row.count),
  ];
  final writes = checkPlan(
    localHabitId: local.id,
    backupHabitId: null,
    localChecks: localChecks,
    backupChecks: mappedChecks,
  );
  final span = mergedSpan(
    local: local,
    backup: backup,
    days: [
      for (final row in localChecks)
        if (row.habitId == local.id) row.dayKey,
      for (final row in mappedChecks) row.dayKey,
    ],
  );
  return MergeEffect(
    startDay: span.start,
    endDay: span.end,
    insertedChecks: writes.where((row) => row.isInsert).length,
    raisedChecks: writes.where((row) => !row.isInsert).length,
    noteConflicts: noteConflictsBetween(
      localHabitId: local.id,
      backupHabitId: backup.id,
      localNotes: localNotes,
      backupNotes: backupNotes,
    ),
    dailyTargetDiffers: local.dailyTarget != backup.dailyTarget,
    periodDiffers: local.periodKind != backup.periodKind || local.periodTarget != backup.periodTarget,
    localDailyTarget: local.dailyTarget,
  );
}

({String start, String? end}) mergedSpan({
  required LocalHabitSnapshot local,
  required BackupHabit backup,
  required List<String> days,
}) {
  var start = local.startDay.compareTo(backup.startDay) <= 0 ? local.startDay : backup.startDay;
  String? end;
  if (local.endDay != null && backup.endDay != null) {
    end = local.endDay!.compareTo(backup.endDay!) >= 0 ? local.endDay : backup.endDay;
  }
  for (final day in days) {
    if (day.compareTo(start) < 0) {
      start = day;
    }
    if (end != null && day.compareTo(end) > 0) {
      end = day;
    }
  }
  return (start: start, end: end);
}

List<MergeCheck> checksFor(Iterable<Object> rows, int habitId) {
  final result = <MergeCheck>[];
  for (final row in rows) {
    if (row is MergeCheck && row.habitId == habitId) {
      result.add(row);
    } else if (row is BackupCheck && row.habitId == habitId) {
      result.add(MergeCheck(habitId: row.habitId, dayKey: row.dayKey, count: row.count));
    }
  }
  return result;
}

List<PlannedCheckWrite> checkPlan({
  required int? localHabitId,
  required int? backupHabitId,
  required List<MergeCheck> localChecks,
  required Iterable<Object> backupChecks,
}) {
  final local = <String, int>{};
  if (localHabitId != null) {
    for (final row in localChecks) {
      if (row.habitId == localHabitId) {
        local[row.dayKey] = row.count;
      }
    }
  }
  final writes = <PlannedCheckWrite>[];
  for (final row in checksFor(backupChecks, backupHabitId ?? localHabitId ?? -1)) {
    final current = local[row.dayKey];
    if (current == null) {
      writes.add(
        PlannedCheckWrite(
          localHabitId: backupHabitId == null ? localHabitId : null,
          backupHabitId: backupHabitId,
          dayKey: row.dayKey,
          count: row.count,
          isInsert: true,
        ),
      );
    } else if (row.count > current) {
      writes.add(
        PlannedCheckWrite(
          localHabitId: localHabitId,
          backupHabitId: null,
          dayKey: row.dayKey,
          count: row.count,
          isInsert: false,
        ),
      );
    }
  }
  return writes;
}

List<NoteConflict> noteConflictsBetween({
  required int localHabitId,
  required int backupHabitId,
  required List<MergeNote> localNotes,
  required Iterable<Object> backupNotes,
}) {
  final local = bodiesByDay(localNotes, localHabitId);
  final backup = bodiesByDay(backupNotes, backupHabitId);
  final days = {...local.keys, ...backup.keys}.toList()..sort();
  final conflicts = <NoteConflict>[];
  for (final day in days) {
    final backupBodies = backup[day] ?? const <String>[];
    if (backupBodies.isEmpty) {
      continue;
    }
    final localBodies = local[day] ?? const <String>[];
    if (localBodies.isEmpty || _covers(localBodies, backupBodies)) {
      continue;
    }
    conflicts.add(NoteConflict(dayKey: day, localBodies: localBodies, backupBodies: backupBodies));
  }
  return conflicts;
}

List<PlannedNoteWrite> notesToImport({
  required int? localHabitId,
  required int? backupHabitId,
  required List<MergeNote> localNotes,
  required Iterable<Object> backupNotes,
}) {
  return notePlan(
    localHabitId: localHabitId,
    backupHabitId: backupHabitId,
    localNotes: localNotes,
    backupNotes: backupNotes,
    choices: const {},
  );
}

List<PlannedNoteWrite> notePlan({
  required int? localHabitId,
  required int? backupHabitId,
  required List<MergeNote> localNotes,
  required Iterable<Object> backupNotes,
  required Map<String, NoteChoice> choices,
}) {
  final owner = backupHabitId ?? localHabitId ?? -1;
  final localOwner = localHabitId ?? -1;
  final local = bodiesByDay(localNotes, localHabitId == null ? -1 : localOwner);
  final backup = bodiesByDay(backupNotes, owner);
  final writes = <PlannedNoteWrite>[];
  for (final day in backup.keys) {
    final backupBodies = backup[day]!;
    final localBodies = local[day] ?? const <String>[];
    final conflict = localBodies.isNotEmpty && !_covers(localBodies, backupBodies);
    final choice = choices[day] ?? NoteChoice.keepLocal;
    if (!conflict) {
      final missing = [for (final body in backupBodies) if (!localBodies.contains(body)) body];
      if (missing.isNotEmpty) {
        writes.add(
          PlannedNoteWrite(
            localHabitId: backupHabitId == null ? localHabitId : null,
            backupHabitId: backupHabitId,
            dayKey: day,
            bodies: missing,
            replace: false,
          ),
        );
      }
      continue;
    }
    if (choice == NoteChoice.keepLocal) {
      continue;
    }
    if (choice == NoteChoice.useBackup) {
      writes.add(
        PlannedNoteWrite(
          localHabitId: localHabitId,
          backupHabitId: null,
          dayKey: day,
          bodies: backupBodies,
          replace: true,
        ),
      );
      continue;
    }
    final missing = [for (final body in backupBodies) if (!localBodies.contains(body)) body];
    if (missing.isNotEmpty) {
      writes.add(
        PlannedNoteWrite(
          localHabitId: localHabitId,
          backupHabitId: null,
          dayKey: day,
          bodies: missing,
          replace: false,
        ),
      );
    }
  }
  return writes;
}

Map<String, List<String>> bodiesByDay(Iterable<Object> notes, int habitId) {
  final grouped = <String, List<String>>{};
  for (final row in notes) {
    final int rowHabit;
    final String day;
    final String body;
    if (row is MergeNote) {
      rowHabit = row.habitId;
      day = row.dayKey;
      body = row.body;
    } else if (row is BackupNote) {
      rowHabit = row.habitId;
      day = row.dayKey;
      body = row.body;
    } else {
      continue;
    }
    if (rowHabit != habitId) {
      continue;
    }
    final list = grouped.putIfAbsent(day, () => []);
    if (!list.contains(body)) {
      list.add(body);
    }
  }
  return grouped;
}

bool _covers(List<String> localBodies, List<String> backupBodies) {
  return backupBodies.every(localBodies.contains);
}
