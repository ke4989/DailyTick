import 'package:drift/drift.dart';
import 'package:habitdone/data/backup_merge.dart';
import 'package:habitdone/data/database.dart';
import 'package:habitdone/data/local_backup.dart';
import 'package:habitdone/domain/app_ui.dart';
import 'package:habitdone/domain/detail_card_orders.dart';
import 'package:habitdone/domain/note_visibility.dart';
import 'package:habitdone/data/note_summary.dart';
import 'package:habitdone/domain/check_in.dart';
import 'package:habitdone/domain/habit_uuid.dart';
import 'package:habitdone/domain/home_order.dart';

import 'dart:convert';

class HabitCategory {
  const HabitCategory({
    required this.id,
    required this.name,
    required this.sortOrder,
  });

  final int id;
  final String name;
  final int sortOrder;
}

class HabitCardData {
  const HabitCardData({
    required this.id,
    this.uuid,
    required this.name,
    this.description,
    required this.emoji,
    required this.color,
    required this.target,
    required this.periodKind,
    required this.periodTarget,
    required this.categoryId,
    required this.categoryName,
    required this.todayCount,
    required this.startDay,
    required this.endDay,
    required this.archived,
    required this.counts,
  });

  final int id;
  final String? uuid;
  final String name;
  final String? description;
  final String emoji;
  final int color;
  final int target;
  final String periodKind;
  final int periodTarget;
  final int? categoryId;
  final String? categoryName;
  final int todayCount;
  final DateTime startDay;
  final DateTime? endDay;
  final bool archived;
  final Map<String, int> counts;
}

class _NoteAccessRevoked implements Exception {
  const _NoteAccessRevoked();
}

class HabitRepository {
  HabitRepository(this._db);

  final AppDatabase _db;

  Future<List<HabitCardData>> load(
    DateTime now, {
    bool todayOnly = false,
    DateTime? since,
  }) async {
    final habits = await (_db.select(
      _db.habits,
    )..orderBy([(row) => OrderingTerm.asc(row.createdAt)])).get();
    final query = _db.select(_db.checks);
    if (todayOnly) {
      query.where((row) => row.dayKey.equals(localDayKey(now)));
    } else if (since != null) {
      query.where((row) => row.dayKey.isBiggerOrEqualValue(localDayKey(since)));
    }
    final checks = await query.get();
    final categories = await _db.select(_db.categories).get();
    final names = {
      for (final category in categories) category.id: category.name,
    };
    final today = localDayKey(now);
    final items = [
      for (final habit in habits)
        HabitCardData(
          id: habit.id,
          uuid: habit.habitUuid,
          name: habit.name,
          description: habit.description,
          emoji: habit.emoji,
          color: habit.color,
          target: habit.dailyTarget,
          periodKind: habit.periodKind,
          periodTarget: habit.periodTarget,
          categoryId: habit.categoryId,
          categoryName: habit.categoryId == null
              ? null
              : names[habit.categoryId],
          todayCount: checks
              .where((row) => row.habitId == habit.id && row.dayKey == today)
              .fold(0, (sum, row) => sum + row.count),
          startDay: habit.startDay.isEmpty
              ? DateTime(
                  habit.createdAt.year,
                  habit.createdAt.month,
                  habit.createdAt.day,
                )
              : _parseDay(habit.startDay),
          endDay: habit.endDay == null ? null : _parseDay(habit.endDay!),
          archived: habit.archived,
          counts: {
            for (final row in checks)
              if (row.habitId == habit.id) row.dayKey: row.count,
          },
        ),
    ];
    return orderHomeHabits(items, await homeHabitOrder(), (item) => item.uuid);
  }

  Future<List<String>> homeHabitOrder() async {
    final row = await _db.select(_db.preferences).getSingleOrNull();
    return decodeHomeOrder(row?.homeHabitOrder ?? '');
  }

  Future<void> setHomeHabitOrder(List<String> order) =>
      _db.transaction(() async {
        final existing = await _db.select(_db.preferences).getSingleOrNull();
        if (existing == null) {
          await _db.into(_db.preferences).insert(_prefs(null));
        }
        await (_db.update(
          _db.preferences,
        )..where((row) => row.id.equals(1))).write(
          PreferencesCompanion(homeHabitOrder: Value(jsonEncode(order))),
        );
      });

  Future<List<String>> homeStorageOrder() async {
    final row = await _db.select(_db.preferences).getSingleOrNull();
    return decodeHomeOrder(row?.homeStorageOrder ?? '');
  }

  Stream<List<String>> watchHomeStorageOrder() => _db
      .select(_db.preferences)
      .watchSingleOrNull()
      .map((row) => decodeHomeOrder(row?.homeStorageOrder ?? ''));

  Future<void> setHomeStorageOrder(List<String> order) =>
      _db.transaction(() async {
        final valid = (await _db.select(_db.habits).get())
            .map((h) => h.habitUuid)
            .toSet();
        final clean = order.where(valid.contains).toSet().toList();
        final existing = await _db.select(_db.preferences).getSingleOrNull();
        if (existing == null) {
          await _db.into(_db.preferences).insert(_prefs(null));
        }
        await (_db.update(_db.preferences)..where((p) => p.id.equals(1))).write(
          PreferencesCompanion(homeStorageOrder: Value(jsonEncode(clean))),
        );
      });

  Future<void> moveHomeStorage(String uuid, {required bool stored}) =>
      _db.transaction(() async {
        final habit = await (_db.select(
          _db.habits,
        )..where((h) => h.habitUuid.equals(uuid))).getSingleOrNull();
        if (habit == null) throw StateError('习惯不存在');
        final order = await homeStorageOrder();
        await setHomeStorageOrder([
          for (final id in order)
            if (id != uuid) id,
          if (stored) uuid,
        ]);
      });

  Future<void> addHabit({
    required String name,
    String? description,
    required String emoji,
    required int color,
    required DateTime now,
    int dailyTarget = 1,
    String periodKind = '',
    int periodTarget = 0,
    int? categoryId,
    DateTime? startDay,
    DateTime? endDay,
  }) => _db.transaction(() async {
    final before = await load(now, todayOnly: true);
    final uuid = newHabitUuid();
    await _db
        .into(_db.habits)
        .insert(
          HabitsCompanion.insert(
            name: name,
            description: Value(_description(description)),
            emoji: Value(emoji),
            color: Value(color),
            dailyTarget: Value(dailyTarget),
            periodKind: Value(periodKind),
            periodTarget: Value(periodTarget),
            categoryId: Value(categoryId),
            startDay: Value(localDayKey(startDay ?? now)),
            endDay: Value(endDay == null ? null : localDayKey(endDay)),
            createdAt: now,
            habitUuid: Value(uuid),
          ),
        );
    await setHomeHabitOrder([
      ...before.map((habit) => habit.uuid).whereType<String>(),
      uuid,
    ]);
  });

  Future<CheckInOutcome> checkIn(int habitId, DateTime now) =>
      _db.transaction(() async {
        final habit = await (_db.select(
          _db.habits,
        )..where((row) => row.id.equals(habitId))).getSingle();
        final day = localDayKey(now);
        final existing =
            await (_db.select(_db.checks)..where(
                  (row) => row.habitId.equals(habitId) & row.dayKey.equals(day),
                ))
                .getSingleOrNull();
        final outcome = applyCheckIn(
          currentCount: existing?.count ?? 0,
          target: habit.dailyTarget,
        );
        if (existing == null) {
          await _db
              .into(_db.checks)
              .insert(
                ChecksCompanion.insert(
                  habitId: habitId,
                  dayKey: day,
                  count: outcome.count,
                ),
              );
        } else if (existing.count != outcome.count) {
          await (_db.update(_db.checks)
                ..where((row) => row.id.equals(existing.id)))
              .write(ChecksCompanion(count: Value(outcome.count)));
        }
        return outcome;
      });

  /// Authoritative range check shared by foreground and desktop actions.
  Future<CheckInOutcome?> checkInAllowed(
    int habitId,
    DateTime day, {
    required DateTime today,
    bool activeOnly = false,
  }) => _db.transaction(() async {
    final habit = await (_db.select(
      _db.habits,
    )..where((row) => row.id.equals(habitId))).getSingleOrNull();
    if (habit == null || (activeOnly && habit.archived)) return null;
    final kind = classifyHabitDay(
      day: day,
      today: today,
      startDay: habit.startDay.isEmpty
          ? habit.createdAt
          : _parseDay(habit.startDay),
      endDay: habit.endDay == null ? null : _parseDay(habit.endDay!),
    );
    return kind == DayWrite.ok ? checkIn(habitId, day) : null;
  });

  /// Retry-safe +1, using the same repository write and domain threshold.
  Future<String> checkInFromWidget({
    required String uuid,
    required String operationId,
    required String requestedDay,
    required DateTime today,
    Future<DateTime> Function()? currentDay,
  }) => _db.transaction(() async {
    final receipt = await (_db.select(
      _db.widgetOperations,
    )..where((row) => row.operationId.equals(operationId))).getSingleOrNull();
    if (receipt != null) return 'alreadyApplied';
    final executionDay = currentDay == null ? today : await currentDay();
    if (requestedDay != localDayKey(executionDay)) return 'expired';
    final habit = await (_db.select(
      _db.habits,
    )..where((row) => row.habitUuid.equals(uuid))).getSingleOrNull();
    if (habit == null) return 'missing';
    if (habit.archived) return 'archived';
    final outcome = await checkInAllowed(
      habit.id,
      executionDay,
      today: executionDay,
      activeOnly: true,
    );
    if (outcome == null) return 'outside';
    await _db
        .into(_db.widgetOperations)
        .insert(
          WidgetOperationsCompanion.insert(
            operationId: operationId,
            createdAt: DateTime.now(),
          ),
        );
    await (_db.delete(_db.widgetOperations)..where(
          (row) => row.createdAt.isSmallerThanValue(
            DateTime.now().subtract(const Duration(days: 30)),
          ),
        ))
        .go();
    return 'recorded';
  });

  Future<CheckInOutcome> decrement(int habitId, DateTime day) =>
      _db.transaction(() async {
        final habit = await (_db.select(
          _db.habits,
        )..where((row) => row.id.equals(habitId))).getSingle();
        final key = localDayKey(day);
        final existing =
            await (_db.select(_db.checks)..where(
                  (row) => row.habitId.equals(habitId) & row.dayKey.equals(key),
                ))
                .getSingleOrNull();
        final outcome = applyDecrement(
          currentCount: existing?.count ?? 0,
          target: habit.dailyTarget,
        );
        if (existing == null || existing.count == outcome.count) {
          return outcome;
        }
        if (outcome.count == 0) {
          await (_db.delete(
            _db.checks,
          )..where((row) => row.id.equals(existing.id))).go();
        } else {
          await (_db.update(_db.checks)
                ..where((row) => row.id.equals(existing.id)))
              .write(ChecksCompanion(count: Value(outcome.count)));
        }
        return outcome;
      });

  Future<void> clearToday(int habitId, DateTime now) async {
    final day = localDayKey(now);
    await (_db.delete(
          _db.checks,
        )..where((row) => row.habitId.equals(habitId) & row.dayKey.equals(day)))
        .go();
  }

  Future<int> weekStart() async {
    final row = await _db.select(_db.preferences).getSingleOrNull();
    return row?.weekStart ?? DateTime.monday;
  }

  Future<String> cardOrderRaw() async {
    final row = await _db.select(_db.preferences).getSingleOrNull();
    return DetailCardOrders.decode(row?.cardOrder ?? '').globalOrder;
  }

  Future<DetailCardOrders> detailCardOrders() async {
    final row = await _db.select(_db.preferences).getSingleOrNull();
    return DetailCardOrders.decode(row?.cardOrder ?? '');
  }

  Stream<DetailCardOrders> watchDetailCardOrders() => _db
      .select(_db.preferences)
      .watchSingleOrNull()
      .map((row) => DetailCardOrders.decode(row?.cardOrder ?? ''));

  Future<void> _writeDetailCardOrders(
    Preference? existing,
    DetailCardOrders orders,
  ) => _db
      .into(_db.preferences)
      .insertOnConflictUpdate(_prefs(existing, cardOrder: orders.encode()));

  Future<void> setUnifiedDetailCardOrder(bool value) =>
      _db.transaction(() async {
        final existing = await _db.select(_db.preferences).getSingleOrNull();
        final orders = DetailCardOrders.decode(existing?.cardOrder ?? '');
        if (orders.unified == value) return;
        await _writeDetailCardOrders(existing, orders.copyWith(unified: value));
      });

  Future<void> setDetailCardOrder(int habitId, List<String> order) =>
      _db.transaction(() async {
        final habit = await (_db.select(
          _db.habits,
        )..where((h) => h.id.equals(habitId))).getSingleOrNull();
        if (habit == null) throw StateError('习惯不存在');
        final existing = await _db.select(_db.preferences).getSingleOrNull();
        final orders = DetailCardOrders.decode(existing?.cardOrder ?? '');
        final stored = serializeCardOrder(order);
        if (stored ==
            serializeCardOrder(orders.orderFor(habit.habitUuid ?? ''))) {
          return;
        }
        final next = orders.unified
            ? orders.copyWith(globalOrder: stored)
            : orders.copyWith(
                byHabit: {...orders.byHabit, habit.habitUuid!: stored},
              );
        await _writeDetailCardOrders(existing, next);
      });

  Future<void> setWeekStart(int weekStart) => _db.transaction(() async {
    final existing = await _db.select(_db.preferences).getSingleOrNull();
    await _db
        .into(_db.preferences)
        .insertOnConflictUpdate(_prefs(existing, weekStart: weekStart));
  });

  Future<bool> showCheckNumbers() async {
    final row = await _db.select(_db.preferences).getSingleOrNull();
    return row?.showCheckNumbers ?? true;
  }

  Future<void> setShowCheckNumbers(bool value) => _db.transaction(() async {
    final existing = await _db.select(_db.preferences).getSingleOrNull();
    await _db
        .into(_db.preferences)
        .insertOnConflictUpdate(_prefs(existing, showCheckNumbers: value));
  });

  Future<AppUi> appUi() async {
    final existing = await _db.select(_db.preferences).getSingleOrNull();
    return AppUi.decode(existing?.uiPrefs ?? '');
  }

  Future<void> setAppUi(AppUi ui) => _db.transaction(() async {
    final existing = await _db.select(_db.preferences).getSingleOrNull();
    await _db
        .into(_db.preferences)
        .insertOnConflictUpdate(
          _prefs(
            existing,
            uiPrefs: jsonEncode({
              ...NoteVisibility.preferences(existing?.uiPrefs ?? ''),
              ...jsonDecode(ui.encode()) as Map<String, dynamic>,
            }),
          ),
        );
  });

  Future<void> setCardOrder(String order) => _db.transaction(() async {
    final existing = await _db.select(_db.preferences).getSingleOrNull();
    await _db
        .into(_db.preferences)
        .insertOnConflictUpdate(
          _prefs(
            existing,
            cardOrder: DetailCardOrders.decode(existing?.cardOrder ?? '')
                .copyWith(globalOrder: order)
                .encode(),
          ),
        );
  });

  Future<void> updateHabit({
    required int id,
    required String name,
    String? description,
    required String emoji,
    required int dailyTarget,
    required DateTime? endDay,
    required int color,
    DateTime? startDay,
    String periodKind = '',
    int periodTarget = 0,
    int? categoryId,
    bool keepCategory = false,
  }) {
    return (_db.update(_db.habits)..where((row) => row.id.equals(id))).write(
      HabitsCompanion(
        name: Value(name),
        description: description == null
            ? const Value.absent()
            : Value(_description(description)),
        emoji: Value(emoji),
        color: Value(color),
        dailyTarget: Value(dailyTarget),
        periodKind: Value(periodKind),
        periodTarget: Value(periodTarget),
        categoryId: keepCategory ? const Value.absent() : Value(categoryId),
        startDay: startDay == null
            ? const Value.absent()
            : Value(localDayKey(startDay)),
        endDay: Value(endDay == null ? null : localDayKey(endDay)),
      ),
    );
  }

  /// Moves the start or the end to [day], then records one check on that day.
  /// Both writes share one transaction.
  Future<CheckInOutcome> adjustBoundAndCheckIn({
    required int habitId,
    required DateTime day,
    required bool moveStart,
  }) {
    return _db.transaction(() async {
      await (_db.update(
        _db.habits,
      )..where((row) => row.id.equals(habitId))).write(
        HabitsCompanion(
          startDay: moveStart ? Value(localDayKey(day)) : const Value.absent(),
          endDay: moveStart ? const Value.absent() : Value(localDayKey(day)),
        ),
      );
      return checkIn(habitId, day);
    });
  }

  Future<List<HabitCategory>> categories() async {
    final rows = await (_db.select(
      _db.categories,
    )..orderBy([(row) => OrderingTerm.asc(row.sortOrder)])).get();
    return [
      for (final row in rows)
        HabitCategory(id: row.id, name: row.name, sortOrder: row.sortOrder),
    ];
  }

  Future<int> addCategory(String name) async {
    final trimmed = name.trim();
    final rows = await _db.select(_db.categories).get();
    final next =
        rows.fold<int>(
          0,
          (max, row) => row.sortOrder > max ? row.sortOrder : max,
        ) +
        1;
    return _db
        .into(_db.categories)
        .insert(
          CategoriesCompanion.insert(name: trimmed, sortOrder: Value(next)),
        );
  }

  Future<void> renameCategory(int id, String name) {
    return (_db.update(_db.categories)..where((row) => row.id.equals(id)))
        .write(CategoriesCompanion(name: Value(name.trim())));
  }

  Future<void> deleteCategory(int id) {
    return _db.transaction(() async {
      await (_db.update(_db.habits)..where((row) => row.categoryId.equals(id)))
          .write(const HabitsCompanion(categoryId: Value(null)));
      await (_db.delete(
        _db.categories,
      )..where((row) => row.id.equals(id))).go();
    });
  }

  Future<void> moveCategory(int id, {required bool up}) async {
    final rows = await categories();
    final index = rows.indexWhere((row) => row.id == id);
    final next = up ? index - 1 : index + 1;
    if (index < 0 || next < 0 || next >= rows.length) {
      return;
    }
    final current = rows[index];
    final other = rows[next];
    await _db.transaction(() async {
      await (_db.update(_db.categories)
            ..where((row) => row.id.equals(current.id)))
          .write(CategoriesCompanion(sortOrder: Value(other.sortOrder)));
      await (_db.update(_db.categories)
            ..where((row) => row.id.equals(other.id)))
          .write(CategoriesCompanion(sortOrder: Value(current.sortOrder)));
    });
  }

  Stream<Set<String>> watchNoteExclusions() => _db
      .select(_db.preferences)
      .watchSingleOrNull()
      .map((row) => NoteVisibility.excluded(row?.uiPrefs ?? ''));

  Stream<({String uuid, bool visible, bool stored})?> watchNoteSettings(
    int id,
  ) => _db
      .customSelect(
        'SELECT h.habit_uuid, p.ui_prefs, p.home_storage_order FROM habits h LEFT JOIN preferences p ON p.id=1 WHERE h.id=?',
        variables: [Variable<int>(id)],
        readsFrom: {_db.habits, _db.preferences},
      )
      .watchSingleOrNull()
      .map((row) {
        if (row == null) return null;
        final uuid = row.readNullable<String>('habit_uuid') ?? '';
        return (
          uuid: uuid,
          visible: !NoteVisibility.excluded(
            row.readNullable<String>('ui_prefs') ?? '',
          ).contains(uuid),
          stored: decodeHomeOrder(
            row.readNullable<String>('home_storage_order') ?? '',
          ).contains(uuid),
        );
      });

  Future<Set<String>> noteExclusions() async => NoteVisibility.excluded(
    (await _db.select(_db.preferences).getSingleOrNull())?.uiPrefs ?? '',
  );

  Future<void> _writeNoteExclusions(Set<String> excluded) async {
    final prefs = await _db.select(_db.preferences).getSingleOrNull();
    final raw = NoteVisibility.write(prefs?.uiPrefs ?? '', excluded);
    if (raw != (prefs?.uiPrefs ?? '')) {
      await _db
          .into(_db.preferences)
          .insertOnConflictUpdate(_prefs(prefs, uiPrefs: raw));
    }
  }

  Future<void> setGlobalNotesVisible(int habitId, bool visible) =>
      _db.transaction(() async {
        final habit = await (_db.select(
          _db.habits,
        )..where((h) => h.id.equals(habitId))).getSingleOrNull();
        if (habit?.habitUuid == null) throw StateError('习惯不存在');
        final excluded = await noteExclusions();
        if (visible) {
          excluded.remove(habit!.habitUuid);
        } else {
          excluded.add(habit!.habitUuid!);
        }
        await _writeNoteExclusions(excluded);
      });

  Selectable<QueryRow> _summarySelection(
    NoteQuery query, {
    int? noteId,
  }) => _db.customSelect(
    '''SELECT n.id, n.habit_id, n.day_key, n.body, h.name, h.emoji, h.archived, $storageMembershipSql AS stored
       $noteJoin WHERE ${noteScope(query)}
       ${noteId == null ? '' : 'AND n.id = ?'}
       ${query.filterHabitId == null ? '' : 'AND h.id = ?'}
       AND (instr(lower(n.body), lower(?)) > 0 OR instr(lower(h.name), lower(?)) > 0)
       ORDER BY n.day_key DESC, n.id DESC LIMIT ?''',
    variables: [
      ...noteScopeVariables(query),
      if (noteId != null) Variable<int>(noteId),
      if (query.filterHabitId != null) Variable<int>(query.filterHabitId!),
      Variable<String>(query.keyword.trim()),
      Variable<String>(query.keyword.trim()),
      Variable<int>(query.limit),
    ],
    readsFrom: {_db.habits, _db.habitNotes, _db.preferences},
  );

  Stream<List<SummaryNote>> watchNoteSummary(NoteQuery query) =>
      _summarySelection(query)
          .watch()
          .map((rows) => rows.map(SummaryNote.new).toList());

  Stream<List<NoteHabit>> watchNoteHabits(NoteQuery query) => _db
      .customSelect(
        'SELECT DISTINCT h.id AS habit_id, h.name, h.emoji $noteJoin WHERE ${noteScope(query)} ORDER BY h.name, h.id',
        variables: noteScopeVariables(query),
        readsFrom: {_db.habits, _db.habitNotes, _db.preferences},
      )
      .watch()
      .map((rows) => rows.map(NoteHabit.new).toList());

  Future<SummaryNote?> summaryNote(NoteQuery query, int id) async {
    final row = await _summarySelection(query, noteId: id).getSingleOrNull();
    return row == null ? null : SummaryNote(row);
  }

  Stream<SummaryNote?> watchSummaryNote(NoteQuery query, int id) =>
      _summarySelection(
        query,
        noteId: id,
      ).watchSingleOrNull().map((row) => row == null ? null : SummaryNote(row));

  Future<bool> changeSummaryNote(
    NoteQuery query,
    int id, {
    String? body,
    required bool Function() stillAllowed,
  }) async {
    try {
      return await _db.transaction(() async {
        if (!stillAllowed()) return false;
        final row = await _summarySelection(
          query,
          noteId: id,
        ).getSingleOrNull();
        if (row == null || !stillAllowed()) return false;
        if (body == null) {
          await deleteNote(id);
        } else {
          await updateNote(id, body);
        }
        // A lifecycle event during the write must roll the transaction back.
        if (!stillAllowed()) throw const _NoteAccessRevoked();
        return true;
      });
    } on _NoteAccessRevoked {
      return false;
    }
  }

  Future<List<HabitNote>> notesFor(int habitId) => _notesQuery(habitId).get();
  Stream<List<HabitNote>> watchNotesFor(int habitId) =>
      _notesQuery(habitId).watch();

  Selectable<HabitNote> _notesQuery(int habitId) => (_db.select(_db.habitNotes)
    ..where((row) => row.habitId.equals(habitId))
    ..orderBy([
      (row) => OrderingTerm.desc(row.dayKey),
      (row) => OrderingTerm.desc(row.id),
    ]));

  Future<void> addNote({
    required int habitId,
    required String dayKey,
    required String body,
  }) {
    return _db
        .into(_db.habitNotes)
        .insert(
          HabitNotesCompanion.insert(
            habitId: habitId,
            dayKey: dayKey,
            body: body,
          ),
        );
  }

  Future<void> updateNote(int id, String body) {
    return (_db.update(_db.habitNotes)..where((row) => row.id.equals(id)))
        .write(HabitNotesCompanion(body: Value(body)));
  }

  Future<void> setArchived(int id, bool archived) {
    return (_db.update(_db.habits)..where((row) => row.id.equals(id))).write(
      HabitsCompanion(archived: Value(archived)),
    );
  }

  /// Removes one habit, its checks and notes, and its home-order slot.
  /// Widget bindings stay attached to the deleted UUID and therefore cannot
  /// resolve to another habit.
  Future<void> deleteHabit(int id) => _db.transaction(() async {
    final habit = await (_db.select(
      _db.habits,
    )..where((row) => row.id.equals(id))).getSingleOrNull();
    if (habit == null) throw StateError('习惯不存在');
    await (_db.delete(_db.checks)..where((row) => row.habitId.equals(id))).go();
    await (_db.delete(
      _db.habitNotes,
    )..where((row) => row.habitId.equals(id))).go();
    final removed = await (_db.delete(
      _db.habits,
    )..where((row) => row.id.equals(id))).go();
    if (removed != 1) throw StateError('习惯不存在');
    final uuid = habit.habitUuid;
    if (uuid != null) {
      final order = await homeHabitOrder();
      await setHomeHabitOrder([
        for (final item in order)
          if (item != uuid) item,
      ]);
      await setHomeStorageOrder([
        for (final item in await homeStorageOrder())
          if (item != uuid) item,
      ]);
      final exclusions = await noteExclusions();
      if (exclusions.remove(uuid)) await _writeNoteExclusions(exclusions);
      final existing = await _db.select(_db.preferences).getSingleOrNull();
      final orders = DetailCardOrders.decode(existing?.cardOrder ?? '');
      if (orders.byHabit.containsKey(uuid)) {
        await _writeDetailCardOrders(
          existing,
          orders.copyWith(byHabit: {...orders.byHabit}..remove(uuid)),
        );
      }
    }
  });

  Future<void> deleteNote(int id) {
    return (_db.delete(_db.habitNotes)..where((row) => row.id.equals(id))).go();
  }

  Future<String> exportBackup() {
    return _db.transaction(() => _exportBackup());
  }

  Future<String> _exportBackup() async {
    final preferences = await _db.select(_db.preferences).getSingleOrNull();
    final categories = await _db.select(_db.categories).get();
    final habits = await _db.select(_db.habits).get();
    final checks = await _db.select(_db.checks).get();
    final notes = await _db.select(_db.habitNotes).get();
    final orders = DetailCardOrders.decode(preferences?.cardOrder ?? '');
    final excludedNotes = NoteVisibility.excluded(preferences?.uiPrefs ?? '');
    return LocalBackup(
      weekStart: preferences?.weekStart ?? DateTime.monday,
      showCheckNumbers: preferences?.showCheckNumbers ?? true,
      cardOrder: orders.globalOrder,
      unifiedDetailCardOrder: orders.unified,
      homeHabitOrder: await homeHabitOrder(),
      homeStorageOrder: await homeStorageOrder(),
      categories: [
        for (final row in categories)
          BackupCategory(id: row.id, name: row.name, sortOrder: row.sortOrder),
      ],
      habits: [
        for (final row in habits)
          BackupHabit(
            id: row.id,
            name: row.name,
            description: row.description,
            emoji: row.emoji,
            color: row.color,
            dailyTarget: row.dailyTarget,
            periodKind: row.periodKind,
            periodTarget: row.periodTarget,
            categoryId: row.categoryId,
            startDay: row.startDay,
            endDay: row.endDay,
            archived: row.archived,
            createdAt: row.createdAt.toUtc().toIso8601String(),
            uuid: row.habitUuid,
            detailCardOrder: orders.byHabit[row.habitUuid],
            showInGlobalNotes: !excludedNotes.contains(row.habitUuid),
          ),
      ],
      checks: [
        for (final row in checks)
          BackupCheck(
            habitId: row.habitId,
            dayKey: row.dayKey,
            count: row.count,
          ),
      ],
      notes: [
        for (final row in notes)
          BackupNote(habitId: row.habitId, dayKey: row.dayKey, body: row.body),
      ],
    ).encode();
  }

  Future<ImportAnalysis> analyzeBackup(LocalBackup backup) async {
    backup.validate();
    final categories = await _db.select(_db.categories).get();
    final habits = await _db.select(_db.habits).get();
    final checks = await _db.select(_db.checks).get();
    final notes = await _db.select(_db.habitNotes).get();
    return analyzeImport(
      categories: [
        for (final row in categories) MergeCategory(id: row.id, name: row.name),
      ],
      habits: [
        for (final row in habits)
          LocalHabitSnapshot(
            id: row.id,
            uuid: row.habitUuid,
            name: row.name,
            description: row.description,
            emoji: row.emoji,
            color: row.color,
            dailyTarget: row.dailyTarget,
            periodKind: row.periodKind,
            periodTarget: row.periodTarget,
            categoryId: row.categoryId,
            startDay: row.startDay,
            endDay: row.endDay,
            archived: row.archived,
            createdAt: row.createdAt.toUtc().toIso8601String(),
            categoryName: row.categoryId == null
                ? null
                : categories
                      .where((item) => item.id == row.categoryId)
                      .firstOrNull
                      ?.name,
          ),
      ],
      checks: [
        for (final row in checks)
          MergeCheck(
            habitId: row.habitId,
            dayKey: row.dayKey,
            count: row.count,
          ),
      ],
      notes: [
        for (final row in notes)
          MergeNote(habitId: row.habitId, dayKey: row.dayKey, body: row.body),
      ],
      backup: backup,
    );
  }

  Future<ImportPlan> restoreBackup(
    LocalBackup backup, {
    ImportDecisions decisions = const ImportDecisions(),
  }) async {
    final analysis = await analyzeBackup(backup);
    final plan = buildImportPlan(analysis, decisions);
    await applyImportPlan(plan, backup: backup, stamp: importStamp(analysis));
    return plan;
  }

  Future<void> applyImportPlan(
    ImportPlan plan, {
    required LocalBackup backup,
    required String stamp,
  }) async {
    await _db.transaction(() async {
      final current = importStamp(await analyzeBackup(backup));
      if (current != stamp) {
        throw const ImportChanged();
      }
      final before = await load(DateTime.now());
      final beforeOrder = before
          .map((habit) => habit.uuid)
          .whereType<String>()
          .toList();
      final existingPrefs = await _db.select(_db.preferences).getSingleOrNull();
      final localOrders = DetailCardOrders.decode(
        existingPrefs?.cardOrder ?? '',
      );
      final importedOrders =
          (before.isEmpty
                  ? DetailCardOrders(
                      globalOrder: serializeCardOrder(
                        normalizeCardOrder(backup.cardOrder),
                      ),
                      unified: backup.unifiedDetailCardOrder,
                    )
                  : localOrders)
              .copyWith(
                byHabit: {
                  if (before.isNotEmpty) ...localOrders.byHabit,
                  for (final row in plan.inserts)
                    if (row.source.detailCardOrder != null)
                      row.uuid: serializeCardOrder(
                        normalizeCardOrder(row.source.detailCardOrder),
                      ),
                },
              );
      if (importedOrders.encode() != localOrders.encode()) {
        await _writeDetailCardOrders(existingPrefs, importedOrders);
      }
      final categoryIds = Map<int, int>.from(plan.existingCategoryIds);
      final usedCategoryIds = {
        for (final row in await _db.select(_db.categories).get()) row.id,
      };
      for (final row in plan.categoriesToCreate) {
        final id = usedCategoryIds.contains(row.id)
            ? await _db
                  .into(_db.categories)
                  .insert(
                    CategoriesCompanion.insert(
                      name: row.name,
                      sortOrder: Value(row.sortOrder),
                    ),
                  )
            : await _db
                  .into(_db.categories)
                  .insert(
                    CategoriesCompanion.insert(
                      id: Value(row.id),
                      name: row.name,
                      sortOrder: Value(row.sortOrder),
                    ),
                  );
        usedCategoryIds.add(id);
        categoryIds[row.id] = id;
      }
      final habitIds = <int, int>{};
      for (final row in plan.inserts) {
        final id = await _db
            .into(_db.habits)
            .insert(
              HabitsCompanion.insert(
                id: row.reuseBackupId
                    ? Value(row.source.id)
                    : const Value.absent(),
                name: row.source.name,
                description: Value(row.source.description),
                emoji: Value(row.source.emoji),
                color: Value(row.source.color),
                dailyTarget: Value(row.source.dailyTarget),
                periodKind: Value(row.source.periodKind),
                periodTarget: Value(row.source.periodTarget),
                categoryId: Value(
                  row.source.categoryId == null
                      ? null
                      : categoryIds[row.source.categoryId],
                ),
                startDay: Value(row.source.startDay),
                endDay: Value(row.source.endDay),
                archived: Value(row.source.archived),
                createdAt: DateTime.parse(row.source.createdAt),
                habitUuid: Value(row.uuid),
              ),
            );
        habitIds[row.source.id] = id;
      }
      if (plan.inserts.isNotEmpty) {
        final exclusions = await noteExclusions();
        for (final row in plan.inserts) {
          if (row.source.showInGlobalNotes) {
            exclusions.remove(row.uuid);
          } else {
            exclusions.add(row.uuid);
          }
        }
        await _writeNoteExclusions(exclusions);
        final bySourceUuid = {
          for (final row in plan.inserts)
            if (row.source.uuid != null) row.source.uuid!: row.uuid,
        };
        final imported = <String>{
          for (final id in backup.homeHabitOrder)
            if (bySourceUuid.containsKey(id)) bySourceUuid[id]!,
          for (final row in plan.inserts) row.uuid,
        };
        await setHomeHabitOrder([...beforeOrder, ...imported]);
        await setHomeStorageOrder([
          ...await homeStorageOrder(),
          for (final id in backup.homeStorageOrder)
            if (bySourceUuid.containsKey(id)) bySourceUuid[id]!,
        ]);
      }
      for (final row in plan.dateUpdates) {
        await (_db.update(
          _db.habits,
        )..where((item) => item.id.equals(row.habitId))).write(
          HabitsCompanion(
            startDay: Value(row.startDay),
            endDay: Value(row.endDay),
            description: row.description == null
                ? const Value.absent()
                : Value(row.description),
          ),
        );
      }
      for (final row in plan.checks) {
        final habitId = row.localHabitId ?? habitIds[row.backupHabitId]!;
        if (row.isInsert) {
          await _db
              .into(_db.checks)
              .insert(
                ChecksCompanion.insert(
                  habitId: habitId,
                  dayKey: row.dayKey,
                  count: row.count,
                ),
              );
        } else {
          await (_db.update(_db.checks)..where(
                (item) =>
                    item.habitId.equals(habitId) &
                    item.dayKey.equals(row.dayKey),
              ))
              .write(ChecksCompanion(count: Value(row.count)));
        }
      }
      for (final row in plan.notes) {
        final habitId = row.localHabitId ?? habitIds[row.backupHabitId]!;
        if (row.replace) {
          await (_db.delete(_db.habitNotes)..where(
                (item) =>
                    item.habitId.equals(habitId) &
                    item.dayKey.equals(row.dayKey),
              ))
              .go();
        }
        for (final body in row.bodies) {
          await _db
              .into(_db.habitNotes)
              .insert(
                HabitNotesCompanion.insert(
                  habitId: habitId,
                  dayKey: row.dayKey,
                  body: body,
                ),
              );
        }
      }
    });
  }

  Future<
    ({int habits, int checks, int notes, int orphanChecks, int orphanNotes})
  >
  diagnose() async {
    final habits = await _db.select(_db.habits).get();
    final checks = await _db.select(_db.checks).get();
    final notes = await _db.select(_db.habitNotes).get();
    final ids = {for (final row in habits) row.id};
    return (
      habits: habits.length,
      checks: checks.length,
      notes: notes.length,
      orphanChecks: checks.where((row) => !ids.contains(row.habitId)).length,
      orphanNotes: notes.where((row) => !ids.contains(row.habitId)).length,
    );
  }
}

PreferencesCompanion _prefs(
  Preference? existing, {
  int? weekStart,
  String? cardOrder,
  bool? showCheckNumbers,
  String? uiPrefs,
}) {
  return PreferencesCompanion.insert(
    id: const Value(1),
    weekStart: weekStart ?? existing?.weekStart ?? DateTime.monday,
    cardOrder: Value(cardOrder ?? existing?.cardOrder ?? ''),
    showCheckNumbers: Value(
      showCheckNumbers ?? existing?.showCheckNumbers ?? true,
    ),
    uiPrefs: Value(uiPrefs ?? existing?.uiPrefs ?? ''),
    homeHabitOrder: Value(existing?.homeHabitOrder ?? ''),
    homeStorageOrder: Value(existing?.homeStorageOrder ?? ''),
  );
}

String? _description(String? value) =>
    value == null || value.trim().isEmpty ? null : value.trim();

DateTime _parseDay(String value) {
  final parts = value.split('-');
  return DateTime(
    int.parse(parts[0]),
    int.parse(parts[1]),
    int.parse(parts[2]),
  );
}
