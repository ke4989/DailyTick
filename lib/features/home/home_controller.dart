import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:habitdone/data/database.dart';
import 'package:habitdone/data/habit_repository.dart';
import 'package:habitdone/domain/app_ui.dart';
import 'package:habitdone/domain/check_in.dart';
import 'package:habitdone/domain/detail_card_orders.dart';

final databaseProvider = Provider<AppDatabase>((ref) {
  final database = AppDatabase(openAppDatabase());
  ref.onDispose(database.close);
  return database;
});

final categoriesProvider = FutureProvider<List<HabitCategory>>((ref) {
  return ref.watch(habitRepositoryProvider).categories();
});

final habitRepositoryProvider = Provider<HabitRepository>((ref) {
  return HabitRepository(ref.watch(databaseProvider));
});

final homeHabitsProvider =
    AsyncNotifierProvider<HomeHabits, List<HabitCardData>>(HomeHabits.new);

final weekStartProvider = AsyncNotifierProvider<WeekStartController, int>(
  WeekStartController.new,
);

class WeekStartController extends AsyncNotifier<int> {
  @override
  Future<int> build() {
    return ref.watch(habitRepositoryProvider).weekStart();
  }

  Future<void> setWeekStart(int weekStart) async {
    await ref.read(habitRepositoryProvider).setWeekStart(weekStart);
    state = AsyncData(weekStart);
  }
}

final homeStorageProvider = StreamProvider<List<String>>((ref) => ref.watch(habitRepositoryProvider).watchHomeStorageOrder());

final homeOrderProvider = AsyncNotifierProvider<HomeOrderController, List<String>>(HomeOrderController.new);

class HomeOrderController extends AsyncNotifier<List<String>> {
  @override
  Future<List<String>> build() => ref.watch(habitRepositoryProvider).homeHabitOrder();

  Future<void> save(List<String> order) async {
    await ref.read(habitRepositoryProvider).setHomeHabitOrder(order);
    state = AsyncData(order);
  }
}

final detailCardOrdersProvider = StreamProvider<DetailCardOrders>(
  (ref) => ref.watch(habitRepositoryProvider).watchDetailCardOrders(),
);

final detailCardOrderProvider = Provider.autoDispose.family<List<String>, String>((ref, uuid) {
  final order = ref.watch(detailCardOrdersProvider.select((state) =>
    (state.value ?? const DetailCardOrders()).orderFor(uuid).join(',')));
  return order.split(',');
});

final showCheckNumbersProvider = AsyncNotifierProvider<ShowNumbersController, bool>(
  ShowNumbersController.new,
);

class ShowNumbersController extends AsyncNotifier<bool> {
  @override
  Future<bool> build() {
    return ref.watch(habitRepositoryProvider).showCheckNumbers();
  }

  Future<void> setValue(bool value) async {
    await ref.read(habitRepositoryProvider).setShowCheckNumbers(value);
    state = AsyncData(value);
  }
}

final appUiProvider = AsyncNotifierProvider<AppUiController, AppUi>(AppUiController.new);

class AppUiController extends AsyncNotifier<AppUi> {
  @override
  Future<AppUi> build() {
    return ref.watch(habitRepositoryProvider).appUi();
  }

  Future<void> save(AppUi value) async {
    final previous = state.value;
    state = AsyncData(value);
    try {
      await ref.read(habitRepositoryProvider).setAppUi(value);
    } catch (error) {
      if (previous != null) {
        state = AsyncData(previous);
      }
      rethrow;
    }
  }
}

class HomeHabits extends AsyncNotifier<List<HabitCardData>> {
  bool _busy = false;
  int _loadGeneration = 0;

  @override
  Future<List<HabitCardData>> build() {
    return ref.watch(habitRepositoryProvider).load(DateTime.now());
  }

  Future<void> addHabit({
    required String name,
    String? description,
    required String emoji,
    required int color,
    int dailyTarget = 1,
    String periodKind = '',
    int periodTarget = 0,
    int? categoryId,
    DateTime? startDay,
    DateTime? endDay,
  }) async {
    final trimmed = name.trim();
    if (trimmed.isEmpty || _busy) {
      return;
    }
    _busy = true;
    try {
      await ref.read(habitRepositoryProvider).addHabit(
        name: trimmed,
        description: description,
        emoji: emoji.trim().isEmpty ? '⭐' : emoji.trim(),
        color: color,
        dailyTarget: dailyTarget,
        periodKind: periodKind,
        periodTarget: periodTarget,
        categoryId: categoryId,
        startDay: startDay,
        endDay: endDay,
        now: DateTime.now(),
      );
      await _publish();
    } finally {
      _busy = false;
    }
  }

  Future<CheckInOutcome?> adjustBoundAndCheckIn({
    required int habitId,
    required DateTime day,
    required bool moveStart,
  }) async {
    if (_busy) {
      return null;
    }
    final habit = state.value?.where((item) => item.id == habitId).firstOrNull;
    if (habit == null) {
      return null;
    }
    final kind = classifyHabitDay(
      day: day,
      today: DateTime.now(),
      startDay: habit.startDay,
      endDay: habit.endDay,
    );
    final allowed = moveStart ? kind == DayWrite.beforeStart : kind == DayWrite.afterEnd;
    if (!allowed) {
      return null;
    }
    _busy = true;
    try {
      final outcome = await ref.read(habitRepositoryProvider).adjustBoundAndCheckIn(
        habitId: habitId,
        day: day,
        moveStart: moveStart,
      );
      await _publish();
      return outcome;
    } finally {
      _busy = false;
    }
  }

  Future<CheckInOutcome?> checkIn(int habitId) {
    return checkInOn(habitId, DateTime.now());
  }

  Future<CheckInOutcome?> checkInOn(int habitId, DateTime day) async {
    if (_busy || !_canCheckIn(habitId, day)) {
      return null;
    }
    _busy = true;
    try {
      final outcome = await ref.read(habitRepositoryProvider).checkInAllowed(habitId, day, today: DateTime.now());
      await _publish();
      return outcome;
    } finally {
      _busy = false;
    }
  }

  Future<CheckInOutcome?> decrementOn(int habitId, DateTime day) async {
    if (_busy || !_canEdit(habitId, day)) {
      return null;
    }
    _busy = true;
    try {
      final outcome = await ref.read(habitRepositoryProvider).decrement(habitId, day);
      await _publish();
      return outcome;
    } finally {
      _busy = false;
    }
  }

  Future<bool> clearDay(int habitId, DateTime day) async {
    if (_busy || !_canEdit(habitId, day)) {
      return false;
    }
    _busy = true;
    try {
      await ref.read(habitRepositoryProvider).clearToday(habitId, day);
      await _publish();
      return true;
    } finally {
      _busy = false;
    }
  }

  Future<void> refresh() => _publish();

  Future<void> _publish() async {
    final generation = ++_loadGeneration;
    final items = await ref.read(habitRepositoryProvider).load(DateTime.now());
    if (ref.mounted && generation == _loadGeneration) state = AsyncData(items);
  }

  bool _canCheckIn(int habitId, DateTime day) {
    final kind = _kind(habitId, day);
    return kind == DayWrite.ok;
  }

  bool _canEdit(int habitId, DateTime day) {
    return _kind(habitId, day) == DayWrite.ok;
  }

  DayWrite? _kind(int habitId, DateTime day) {
    final habit = state.value?.where((item) => item.id == habitId).firstOrNull;
    if (habit == null) {
      return null;
    }
    return classifyHabitDay(
      day: day,
      today: DateTime.now(),
      startDay: habit.startDay,
      endDay: habit.endDay,
    );
  }
}
