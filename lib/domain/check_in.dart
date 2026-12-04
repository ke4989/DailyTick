/// One tap on a habit for a single local day.
class CheckInOutcome {
  const CheckInOutcome({
    required this.count,
    required this.target,
    required this.completedToday,
    required this.justCompleted,
  });

  final int count;
  final int target;
  final bool completedToday;

  /// True only on the tap that first reaches [target].
  final bool justCompleted;
}

/// Removes one count. Zero deletes the day. This does not remove notes.
CheckInOutcome applyDecrement({required int currentCount, required int target}) {
  if (currentCount <= 0) {
    return CheckInOutcome(
      count: 0,
      target: target,
      completedToday: false,
      justCompleted: false,
    );
  }
  final next = currentCount - 1;
  return CheckInOutcome(
    count: next,
    target: target,
    completedToday: next >= target && target > 0,
    justCompleted: false,
  );
}

/// One tap adds one count. The target is only the completion threshold,
/// so the stored count may pass it for every target, including 1.
/// [CheckInOutcome.justCompleted] is true only on the tap that first
/// reaches the threshold.
CheckInOutcome applyCheckIn({required int currentCount, required int target}) {
  final next = currentCount + 1;
  final completed = next >= target;
  return CheckInOutcome(
    count: next,
    target: target,
    completedToday: completed,
    justCompleted: currentCount < target && completed,
  );
}

/// True when removing one count would leave the done section.
bool dropsBelowTarget({required int count, required int target}) {
  return count > 0 && count - 1 < target;
}

enum DayWrite { ok, future, beforeStart, afterEnd }

/// Future days are rejected because the original backfill rule was not
/// recovered. That is a provisional limit, not a confirmed original rule.
DayWrite classifyHabitDay({
  required DateTime day,
  required DateTime today,
  required DateTime startDay,
  DateTime? endDay,
}) {
  final date = _dateOnly(day);
  final current = _dateOnly(today);
  final start = _dateOnly(startDay);
  if (date.isBefore(start)) {
    return DayWrite.beforeStart;
  }
  if (endDay != null && date.isAfter(_dateOnly(endDay))) {
    return DayWrite.afterEnd;
  }
  if (date.isAfter(current)) {
    return DayWrite.future;
  }
  return DayWrite.ok;
}

bool isOutsideHabitDay({
  required DateTime day,
  required DateTime startDay,
  DateTime? endDay,
}) {
  final kind = classifyHabitDay(day: day, today: day, startDay: startDay, endDay: endDay);
  return kind == DayWrite.beforeStart || kind == DayWrite.afterEnd;
}

const noteDotTop = 29.0;
const noteDotExtent = 3.5;

DateTime _dateOnly(DateTime value) {
  return DateTime(value.year, value.month, value.day);
}

String localDayKey(DateTime local) {
  final day = DateTime(local.year, local.month, local.day);
  final month = day.month.toString().padLeft(2, '0');
  final date = day.day.toString().padLeft(2, '0');
  return '${day.year}-$month-$date';
}

/// Consecutive completed days ending today, or ending yesterday when today
/// is still open. This rule is provisional: the original streak algorithm
/// was not decompiled.
int provisionalCurrentStreak({
  required Set<String> completedDayKeys,
  required DateTime today,
}) {
  var cursor = DateTime(today.year, today.month, today.day);
  if (!completedDayKeys.contains(localDayKey(cursor))) {
    cursor = cursor.subtract(const Duration(days: 1));
  }
  var streak = 0;
  while (completedDayKeys.contains(localDayKey(cursor))) {
    streak += 1;
    cursor = cursor.subtract(const Duration(days: 1));
  }
  return streak;
}
