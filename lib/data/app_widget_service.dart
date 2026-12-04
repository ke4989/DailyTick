import 'package:habitdone/data/habit_repository.dart';
import 'package:habitdone/domain/app_ui.dart';
import 'package:habitdone/domain/check_in.dart';
import 'package:habitdone/domain/heatmap_color.dart';
import 'package:habitdone/domain/home_board.dart';
import 'package:habitdone/theme/app_theme.dart';
import 'package:material_ui/material_ui.dart';

/// The desktop bridge only calls the real repository. No separate write model.
class AppWidgetService {
  AppWidgetService(this.repository, {this.currentDay});
  final HabitRepository repository;
  final Future<DateTime> Function()? currentDay;

  Future<List<Map<String, Object?>>> snapshot(DateTime today) async {
    final current = DateTime(today.year, today.month, today.day);
    final weekStart = await repository.weekStart();
    final ui = await repository.appUi();
    final windowStart = startOfWeek(current, weekStart).subtract(const Duration(days: heatmapPastWeeks * 7));
    final habits = await repository.load(current, since: windowStart);
    return [
      for (final habit in habits)
        if (habit.uuid?.isNotEmpty == true) _habitSnapshot(habit, current, weekStart, ui),
    ];
  }

  Map<String, Object?> _habitSnapshot(HabitCardData habit, DateTime today, int weekStart, AppUi ui) {
    final theme = habitColor(habit.color);
    final columns = buildHeatmap(
      today: today,
      startDay: habit.startDay,
      endDay: habit.endDay,
      counts: habit.counts,
      weekStart: weekStart,
    );
    final light = _cells(columns, habit, theme, ui, Brightness.light);
    final dark = _cells(columns, habit, theme, ui, Brightness.dark);
    final week = startOfWeek(today, weekStart);
    return {
      'uuid': habit.uuid,
      'name': habit.name,
      'description': habit.description ?? '',
      'emoji': habit.emoji,
      'color': habit.color,
      'theme': theme.toARGB32(),
      'tile': habitTint(theme, 0.38).toARGB32(),
      'count': habit.todayCount,
      'target': habit.target,
      'week': _completedDays(habit, week, today),
      'month': _completedDays(habit, DateTime(today.year, today.month, 1), today),
      'day': localDayKey(today),
      'status': habit.archived
          ? 'archived'
          : switch (classifyHabitDay(day: today, today: today, startDay: habit.startDay, endDay: habit.endDay)) {
              DayWrite.ok => 'active',
              DayWrite.beforeStart => 'beforeStart',
              DayWrite.afterEnd => 'afterEnd',
              DayWrite.future => 'future',
            },
      'accentLight': historyRecordDashColor(theme, Brightness.light).toARGB32(),
      'accentDark': historyRecordDashColor(theme, Brightness.dark).toARGB32(),
      'todayIndex': light.$1,
      'cellsLight': light.$2,
      'dashLight': light.$3,
      'cellsDark': dark.$2,
      'dashDark': dark.$3,
    };
  }

  int _completedDays(HabitCardData habit, DateTime start, DateTime today) {
    if (habit.target <= 0) return 0;
    var total = 0;
    for (var day = start; !day.isAfter(today); day = day.add(const Duration(days: 1))) {
      final count = habit.counts[localDayKey(day)] ?? 0;
      if (count >= habit.target && !isOutsideHabitDay(day: day, startDay: habit.startDay, endDay: habit.endDay)) {
        total++;
      }
    }
    return total;
  }

  (int, List<int>, List<int>) _cells(
    List<List<HeatmapCell>> columns,
    HabitCardData habit,
    Color theme,
    AppUi ui,
    Brightness brightness,
  ) {
    final fills = <int>[];
    final dashes = <int>[];
    var todayIndex = -1;
    for (final column in columns) {
      for (final cell in column) {
        if (cell.isToday) todayIndex = fills.length;
        final style = yearCellStyle(
          outside: !cell.inRange,
          future: false,
          count: cell.count,
          target: habit.target,
          habit: theme,
          tintEmpty: ui.yearEmptyTheme,
          colorCompleted: ui.yearCompleteBackground,
          brightness: brightness,
        );
        fills.add(style.color.toARGB32());
        dashes.add(style.dashColor?.toARGB32() ?? 0);
      }
    }
    return (todayIndex, fills, dashes);
  }

  Future<String> record({
    required String uuid,
    required String operationId,
    required String requestedDay,
    required DateTime today,
  }) => repository.checkInFromWidget(
    uuid: uuid,
    operationId: operationId,
    requestedDay: requestedDay,
    today: today,
    currentDay: currentDay,
  );
}
