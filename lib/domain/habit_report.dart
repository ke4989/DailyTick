import 'package:habitdone/domain/check_in.dart';
import 'package:habitdone/domain/home_board.dart';

export 'detail_card_orders.dart'
    show defaultCardOrder, normalizeCardOrder, serializeCardOrder;

class SpanStats {
  const SpanStats({
    required this.eligibleDays,
    required this.metDays,
    required this.checkTotal,
    required this.extra,
  });

  final int eligibleDays;
  final int metDays;
  final int checkTotal;
  final int extra;

  double get rate => eligibleDays == 0 ? 0 : metDays / eligibleDays;
}

class PeriodFacts {
  const PeriodFacts({
    required this.start,
    required this.end,
    required this.elapsedDays,
    required this.spanDays,
  });

  final DateTime start;
  final DateTime? end;
  final int elapsedDays;
  final int? spanDays;

  bool get openEnded => end == null;
}

class HabitReport {
  const HabitReport({
    required this.period,
    required this.week,
    required this.weekCounts,
    required this.month,
    required this.year,
    required this.yearMonths,
  });

  final PeriodFacts period;
  final SpanStats week;
  final List<int?> weekCounts;
  final SpanStats month;
  final SpanStats year;
  final List<int> yearMonths;
}

/// A day counts in a period rate when it falls inside the habit, including
/// days that have not arrived. The three original screenshots match
/// 2/7, 4/30 and 13/122 only if those future days stay in the denominator.
/// That match is evidence, not a decompiled formula. Checking in on a future
/// day is a separate rule and stays refused.
bool dayInHabit({
  required DateTime day,
  required DateTime start,
  required DateTime? end,
}) {
  final date = DateTime(day.year, day.month, day.day);
  final first = DateTime(start.year, start.month, start.day);
  if (date.isBefore(first)) {
    return false;
  }
  if (end != null && date.isAfter(DateTime(end.year, end.month, end.day))) {
    return false;
  }
  return true;
}

SpanStats summarizeSpan({
  required DateTime from,
  required DateTime to,
  required DateTime start,
  required DateTime? end,
  required int target,
  required Map<String, int> counts,
}) {
  var eligible = 0;
  var met = 0;
  var checks = 0;
  var extra = 0;
  var cursor = DateTime(from.year, from.month, from.day);
  final last = DateTime(to.year, to.month, to.day);
  while (!cursor.isAfter(last)) {
    if (dayInHabit(day: cursor, start: start, end: end)) {
      eligible += 1;
      final count = counts[localDayKey(cursor)] ?? 0;
      checks += count;
      if (target > 0 && count >= target) {
        met += 1;
        extra += count - target;
      }
    }
    cursor = cursor.add(const Duration(days: 1));
  }
  return SpanStats(
    eligibleDays: eligible,
    metDays: met,
    checkTotal: checks,
    extra: extra,
  );
}

PeriodFacts periodFacts({
  required DateTime start,
  required DateTime? end,
  required DateTime today,
}) {
  final first = DateTime(start.year, start.month, start.day);
  final current = DateTime(today.year, today.month, today.day);
  final limit = end == null
      ? current
      : DateTime(end.year, end.month, end.day).isBefore(current)
      ? DateTime(end.year, end.month, end.day)
      : current;
  final elapsed = limit.isBefore(first) ? 0 : limit.difference(first).inDays + 1;
  final span = end == null
      ? null
      : DateTime(end.year, end.month, end.day).difference(first).inDays + 1;
  return PeriodFacts(start: first, end: end, elapsedDays: elapsed, spanDays: span);
}

HabitReport buildHabitReport({
  required DateTime today,
  required DateTime start,
  required DateTime? end,
  required int target,
  required Map<String, int> counts,
  required int weekStart,
  required DateTime weekFocus,
  required DateTime month,
  required int year,
}) {
  final week = startOfWeek(weekFocus, weekStart);
  final monthStart = DateTime(month.year, month.month);
  final monthEnd = DateTime(month.year, month.month + 1, 0);
  final yearStart = DateTime(year);
  final yearEnd = DateTime(year, 12, 31);
  return HabitReport(
    period: periodFacts(start: start, end: end, today: today),
    week: summarizeSpan(
      from: week,
      to: week.add(const Duration(days: 6)),
      start: start,
      end: end,
      target: target,
      counts: counts,
    ),
    weekCounts: [
      for (var index = 0; index < 7; index++)
        dayInHabit(
          day: week.add(Duration(days: index)),
          start: start,
          end: end,
        )
            ? (counts[localDayKey(week.add(Duration(days: index)))] ?? 0)
            : null,
    ],
    month: summarizeSpan(
      from: monthStart,
      to: monthEnd,
      start: start,
      end: end,
      target: target,
      counts: counts,
    ),
    year: summarizeSpan(
      from: yearStart,
      to: yearEnd,
      start: start,
      end: end,
      target: target,
      counts: counts,
    ),
    yearMonths: [
      for (var monthIndex = 1; monthIndex <= 12; monthIndex++)
        summarizeSpan(
          from: DateTime(year, monthIndex),
          to: DateTime(year, monthIndex + 1, 0),
          start: start,
          end: end,
          target: target,
          counts: counts,
        ).metDays,
    ],
  );
}
