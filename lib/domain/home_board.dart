import 'package:habitdone/domain/check_in.dart';

/// Measured on the 2026-11-12 home capture: 7 weekday rows and 24 week
/// columns. Monday is the first row. The outlined Thursday sat in column 17,
/// so this window keeps 16 weeks before the current week. That split is
/// measured for that capture, not recovered from source.
const int heatmapWeekColumns = 24;
const int heatmapPastWeeks = 16;

enum HomeBucket { open, doneToday, ended }

HomeBucket homeBucket({
  required DateTime today,
  required DateTime? endDay,
  required int todayCount,
  required int target,
}) {
  if (endDay != null && _dateOnly(endDay).isBefore(_dateOnly(today))) {
    return HomeBucket.ended;
  }
  if (todayCount >= target) {
    return HomeBucket.doneToday;
  }
  return HomeBucket.open;
}

class HeatmapCell {
  const HeatmapCell({
    required this.day,
    required this.count,
    required this.isToday,
    required this.inRange,
  });

  final DateTime day;
  final int count;
  final bool isToday;
  final bool inRange;
}

List<List<HeatmapCell>> buildHeatmap({
  required DateTime today,
  required DateTime startDay,
  required DateTime? endDay,
  required Map<String, int> counts,
  required int weekStart,
}) {
  final todayOnly = _dateOnly(today);
  final start = _dateOnly(startDay);
  final end = endDay == null ? null : _dateOnly(endDay);
  final first = startOfWeek(todayOnly, weekStart).subtract(
    const Duration(days: heatmapPastWeeks * 7),
  );
  return [
    for (var column = 0; column < heatmapWeekColumns; column++)
      [
        for (var row = 0; row < 7; row++)
          _cell(
            day: first.add(Duration(days: column * 7 + row)),
            today: todayOnly,
            start: start,
            end: end,
            counts: counts,
          ),
      ],
  ];
}

/// Columns from the earliest history year (including stored check dates),
/// through the same last column as [buildHeatmap]. The final
/// [heatmapWeekColumns] match that fixed window, so the home card can keep
/// its resting view and scroll toward older weeks.
List<List<HeatmapCell>> buildHeatmapHistory({
  required DateTime today,
  required DateTime startDay,
  required DateTime? endDay,
  required Map<String, int> counts,
  required int weekStart,
}) {
  final todayOnly = _dateOnly(today);
  final start = _dateOnly(startDay);
  final end = endDay == null ? null : _dateOnly(endDay);
  final windowStart = startOfWeek(
    todayOnly,
    weekStart,
  ).subtract(const Duration(days: heatmapPastWeeks * 7));
  final last = windowStart.add(Duration(days: (heatmapWeekColumns - 1) * 7));
  final firstYear = earliestHistoryYear(
    today: todayOnly,
    startDay: start,
    checkDays: counts.keys,
  );
  final first = startOfWeek(DateTime(firstYear, 1, 1), weekStart);
  final weeks = last.difference(first).inDays ~/ 7 + 1;
  return [
    for (var column = 0; column < weeks; column++)
      [
        for (var row = 0; row < 7; row++)
          _cell(
            day: first.add(Duration(days: column * 7 + row)),
            today: todayOnly,
            start: start,
            end: end,
            counts: counts,
          ),
      ],
  ];
}

/// Every week that touches [year], from the week of 1 January through the
/// week of 31 December.
class YearGrid {
  const YearGrid({required this.firstWeek, required this.weeks});

  final DateTime firstWeek;
  final int weeks;

  DateTime dayAt(int column, int row) {
    return firstWeek.add(Duration(days: column * 7 + row));
  }
}

YearGrid yearGrid(int year, int weekStart) {
  final first = startOfWeek(DateTime(year, 1, 1), weekStart);
  final last = startOfWeek(DateTime(year, 12, 31), weekStart);
  return YearGrid(firstWeek: first, weeks: last.difference(first).inDays ~/ 7 + 1);
}

List<({int column, int month, int year})> yearMonthMarks(YearGrid grid, int year) {
  final marks = <({int column, int month, int year})>[];
  for (var month = 1; month <= 12; month++) {
    final day = DateTime(year, month, 1);
    final column = day.difference(grid.firstWeek).inDays ~/ 7;
    if (column >= 0 && column < grid.weeks) {
      marks.add((column: column, month: month, year: year));
    }
  }
  return marks;
}

List<({int column, int month, int year})> historyMonthMarks(HistoryGrid grid) {
  final marks = <({int column, int month, int year})>[];
  for (var year = grid.firstYear; year <= grid.lastYear; year++) {
    for (var month = 1; month <= 12; month++) {
      final delta = DateTime(year, month, 1).difference(grid.firstWeek).inDays;
      if (delta < 0) {
        continue;
      }
      final column = delta ~/ 7;
      if (column >= grid.weeks) {
        continue;
      }
      marks.add((column: column, month: month, year: year));
    }
  }
  return marks;
}

/// Continuous strip from the earliest of the previous year, habit start year,
/// and a stored check year, through the current year.
class HistoryGrid {
  const HistoryGrid({
    required this.firstWeek,
    required this.weeks,
    required this.firstYear,
    required this.lastYear,
  });

  final DateTime firstWeek;
  final int weeks;
  final int firstYear;
  final int lastYear;

  DateTime dayAt(int column, int row) {
    return firstWeek.add(Duration(days: column * 7 + row));
  }
}

/// Position a year's navigation anchor in its final fully identifiable week.
/// The middle row of the week containing 28 December is always 25–31 December,
/// for every week-start setting, so reporting cannot jump to the next year.
int historyYearColumn(HistoryGrid grid, int year) =>
    (DateTime(year, 12, 28).difference(grid.firstWeek).inDays ~/ 7).clamp(
      0,
      grid.weeks - 1,
    );

int historyVisibleYear(HistoryGrid grid, int column) => grid
    .dayAt(column.clamp(0, grid.weeks - 1), 3)
    .year
    .clamp(grid.firstYear, grid.lastYear);

/// Stored YYYY-MM-DD keys already represent calendar dates, including original
/// punchInDate imports. Zero-count rows remain accessible historical records.
int earliestHistoryYear({
  required DateTime today,
  required DateTime startDay,
  Iterable<String> checkDays = const [],
}) {
  var year = startDay.year < today.year - 1 ? startDay.year : today.year - 1;
  for (final key in checkDays) {
    final checkYear = int.parse(key.substring(0, 4));
    if (checkYear < year) year = checkYear;
  }
  return year;
}

HistoryGrid detailHistoryGrid({
  required DateTime today,
  required DateTime startDay,
  required int weekStart,
  Iterable<String> checkDays = const [],
}) {
  final current = _dateOnly(today);
  final firstYear = earliestHistoryYear(
    today: current,
    startDay: startDay,
    checkDays: checkDays,
  );
  final lastYear = current.year;
  final first = startOfWeek(DateTime(firstYear, 1, 1), weekStart);
  final last = startOfWeek(DateTime(lastYear, 12, 31), weekStart);
  return HistoryGrid(
    firstWeek: first,
    weeks: last.difference(first).inDays ~/ 7 + 1,
    firstYear: firstYear,
    lastYear: lastYear,
  );
}

/// [weekStart] uses DateTime.monday..DateTime.sunday. Changing it only
/// changes layout, not stored check dates.
DateTime startOfWeek(DateTime day, int weekStart) {
  final date = _dateOnly(day);
  return date.subtract(Duration(days: weekOffset(date, weekStart)));
}

int weekdayRow(DateTime day, int weekStart) {
  return weekOffset(day, weekStart);
}

int weekOffset(DateTime day, int weekStart) {
  return (day.weekday - weekStart + 7) % 7;
}

HeatmapCell _cell({
  required DateTime day,
  required DateTime today,
  required DateTime start,
  required DateTime? end,
  required Map<String, int> counts,
}) {
  final afterEnd = end != null && day.isAfter(end);
  final beforeStart = day.isBefore(start);
  return HeatmapCell(
    day: day,
    count: counts[localDayKey(day)] ?? 0,
    isToday: day == today,
    inRange: !beforeStart && !afterEnd,
  );
}

DateTime _dateOnly(DateTime value) {
  return DateTime(value.year, value.month, value.day);
}
