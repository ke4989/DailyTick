import 'package:habitdone/domain/check_in.dart';

class HabitStats {
  const HabitStats({
    required this.currentStreak,
    required this.bestStreak,
    required this.completedDays,
    required this.elapsedDays,
  });

  final int currentStreak;
  final int bestStreak;
  final int completedDays;
  final int elapsedDays;

  /// Provisional: completed days divided by days from the start through today
  /// or the end date, whichever is earlier. The original formula was not recovered.
  double get completionRate {
    if (elapsedDays == 0) {
      return 0;
    }
    return completedDays / elapsedDays;
  }
}

class StreakSpan {
  const StreakSpan({required this.days, this.start, this.end});

  final int days;
  final DateTime? start;
  final DateTime? end;
}

class StreakFacts {
  const StreakFacts({required this.current, required this.best});

  final StreakSpan current;
  final StreakSpan best;
}

/// Current and best runs of days that met [target].
///
/// The current run ends on the last open day when that day is met, otherwise
/// on the day before. That continuation is still provisional. When several
/// runs share the longest length, the best run is the earliest. The counts
/// and the date ranges come from this one walk.
StreakFacts streakFacts({
  required Map<String, int> counts,
  required int target,
  required DateTime startDay,
  required DateTime today,
  DateTime? endDay,
}) {
  const empty = StreakFacts(
    current: StreakSpan(days: 0),
    best: StreakSpan(days: 0),
  );
  final start = DateTime(startDay.year, startDay.month, startDay.day);
  final todayOnly = DateTime(today.year, today.month, today.day);
  final endLimit = endDay == null ? todayOnly : DateTime(endDay.year, endDay.month, endDay.day);
  final last = endLimit.isBefore(todayOnly) ? endLimit : todayOnly;
  if (last.isBefore(start)) {
    return empty;
  }

  var bestDays = 0;
  DateTime? bestStart;
  DateTime? bestEnd;
  var run = 0;
  DateTime? runStart;
  var cursor = start;
  while (!cursor.isAfter(last)) {
    final met = (counts[localDayKey(cursor)] ?? 0) >= target;
    if (met) {
      runStart ??= cursor;
      run += 1;
      if (run > bestDays) {
        bestDays = run;
        bestStart = runStart;
        bestEnd = cursor;
      }
    } else {
      run = 0;
      runStart = null;
    }
    cursor = cursor.add(const Duration(days: 1));
  }

  final todayMet = (counts[localDayKey(last)] ?? 0) >= target;
  final currentEnd = todayMet ? last : last.subtract(const Duration(days: 1));
  var currentDays = 0;
  var probe = currentEnd;
  while (!probe.isBefore(start)) {
    if ((counts[localDayKey(probe)] ?? 0) < target) {
      break;
    }
    currentDays += 1;
    probe = probe.subtract(const Duration(days: 1));
  }
  return StreakFacts(
    current: StreakSpan(
      days: currentDays,
      start: currentDays == 0 ? null : currentEnd.subtract(Duration(days: currentDays - 1)),
      end: currentDays == 0 ? null : currentEnd,
    ),
    best: StreakSpan(days: bestDays, start: bestStart, end: bestEnd),
  );
}

HabitStats summarizeHabit({
  required Map<String, int> counts,
  required int target,
  required DateTime startDay,
  required DateTime today,
  DateTime? endDay,
}) {
  final start = DateTime(startDay.year, startDay.month, startDay.day);
  final todayOnly = DateTime(today.year, today.month, today.day);
  final endLimit = endDay == null ? todayOnly : DateTime(endDay.year, endDay.month, endDay.day);
  final last = endLimit.isBefore(todayOnly) ? endLimit : todayOnly;
  if (last.isBefore(start)) {
    return const HabitStats(
      currentStreak: 0,
      bestStreak: 0,
      completedDays: 0,
      elapsedDays: 0,
    );
  }
  final streaks = streakFacts(
    counts: counts,
    target: target,
    startDay: start,
    today: today,
    endDay: endDay,
  );
  var completed = 0;
  var cursor = start;
  while (!cursor.isAfter(last)) {
    if ((counts[localDayKey(cursor)] ?? 0) >= target) {
      completed += 1;
    }
    cursor = cursor.add(const Duration(days: 1));
  }
  return HabitStats(
    currentStreak: streaks.current.days,
    bestStreak: streaks.best.days,
    completedDays: completed,
    elapsedDays: last.difference(start).inDays + 1,
  );
}
