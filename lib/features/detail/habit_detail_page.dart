import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:habitdone/data/database.dart';
import 'package:habitdone/data/habit_repository.dart';
import 'package:habitdone/domain/check_in.dart';
import 'package:habitdone/domain/day_ring.dart';
import 'package:habitdone/domain/habit_report.dart';
import 'package:habitdone/domain/habit_stats.dart';
import 'package:habitdone/domain/home_board.dart';
import 'package:habitdone/features/common/app_notice.dart';
import 'package:habitdone/features/common/habit_form_sheet.dart';
import 'package:habitdone/features/common/keyboard_lift.dart';
import 'package:habitdone/features/detail/day_ring.dart';
import 'package:habitdone/features/detail/detail_cards.dart';
import 'package:habitdone/features/detail/notes_summary_card.dart';
import 'package:habitdone/domain/note_counts.dart';
import 'package:habitdone/features/detail/year_heatmap.dart';
import 'package:habitdone/features/home/home_controller.dart';
import 'package:habitdone/features/home/undo_dialog.dart';
import 'package:habitdone/features/notes/notes_page.dart';
import 'package:habitdone/theme/app_theme.dart';
import 'package:material_ui/material_ui.dart';

class HabitDetailPage extends ConsumerStatefulWidget {
  const HabitDetailPage({required this.habitId, super.key});

  final int habitId;

  @override
  ConsumerState<HabitDetailPage> createState() => _HabitDetailPageState();
}

class _HabitDetailPageState extends ConsumerState<HabitDetailPage> {
  DateTime _visibleMonth = DateTime(DateTime.now().year, DateTime.now().month);
  DateTime _weekFocus = DateTime.now();
  int _year = DateTime.now().year;
  List<String>? _orderOverride;
  bool _saving = false;
  bool _deleting = false;
  final GlobalKey<YearHeatmapState> _yearStrip = GlobalKey<YearHeatmapState>();

  @override
  Widget build(BuildContext context) {
    final habits = ref.watch(homeHabitsProvider);
    final weekStart = ref.watch(weekStartProvider).value ?? DateTime.monday;
    final showNumbers = ref.watch(showCheckNumbersProvider).value ?? true;
    final tintEmpty = ref.watch(appUiProvider).value?.yearEmptyTheme ?? true;
    final notes = ref.watch(habitNotesProvider(widget.habitId));
    final items = habits.value;
    if (items == null) {
      return const Scaffold(body: Center(child: CircularProgressIndicator()));
    }
    final habit = items.where((item) => item.id == widget.habitId).firstOrNull;
    if (habit == null) {
      return const Scaffold(body: Center(child: Text('习惯不存在')));
    }
    final savedOrder = ref.watch(detailCardOrderProvider(habit.uuid ?? ''));
    final order = _orderOverride ?? savedOrder;
    final today = DateTime.now();
    final color = habitColor(habit.color);
    final stats = summarizeHabit(
      counts: habit.counts,
      target: habit.target,
      startDay: habit.startDay,
      today: today,
      endDay: habit.endDay,
    );
    final report = buildHabitReport(
      today: today,
      start: habit.startDay,
      end: habit.endDay,
      target: habit.target,
      counts: habit.counts,
      weekStart: weekStart,
      weekFocus: _weekFocus,
      month: _visibleMonth,
      year: _year,
    );
    final noteRows = notes.value ?? const <HabitNote>[];
    final statusTop = MediaQuery.paddingOf(context).top;
    final headerIsDark =
        ThemeData.estimateBrightnessForColor(color) == Brightness.dark;
    final statusIcons = headerIsDark
        ? SystemUiOverlayStyle.light
        : SystemUiOverlayStyle.dark;
    final headerIcon = headerIsDark ? Colors.white : labelInk;

    return AnnotatedRegion<SystemUiOverlayStyle>(
      value: statusIcons,
      child: Scaffold(
        resizeToAvoidBottomInset: false,
        backgroundColor: AppColors.of(context).page,
        body: Stack(
          children: [
            Padding(
              padding: EdgeInsets.only(top: statusTop),
              child: ListView(
                padding: EdgeInsets.only(
                  bottom: 24 + MediaQuery.paddingOf(context).bottom,
                ),
                children: [
                  Stack(
                    children: [
                      DetailHeader(
                        name: habit.name,
                        description: habit.description,
                        emoji: habit.emoji,
                        color: color,
                        total: stats.completedDays,
                        chips: [
                          '日打卡 ${habit.target} 次',
                          if (habit.periodKind == 'week' &&
                              habit.periodTarget > 0)
                            '每周达标 ${habit.periodTarget} 天',
                          if (habit.periodKind == 'month' &&
                              habit.periodTarget > 0)
                            '每月达标 ${habit.periodTarget} 天',
                          if (habit.categoryName != null) habit.categoryName!,
                          '小记 ${noteRows.length}',
                          habit.endDay == null
                              ? '长期'
                              : '至 ${_short(habit.endDay!)}',
                        ],
                      ),
                      Positioned(
                        top: 4,
                        left: 8,
                        child: Row(
                          children: [
                            IconButton(
                              tooltip: '关闭',
                              onPressed: () => Navigator.of(context).pop(),
                              icon: Icon(Icons.close, color: headerIcon),
                            ),
                            IconButton(
                              tooltip: '删除',
                              onPressed: _deleting
                                  ? null
                                  : () => _delete(habit),
                              icon: Icon(
                                Icons.delete_outline,
                                color: headerIcon,
                              ),
                            ),
                          ],
                        ),
                      ),
                      Positioned(
                        top: 4,
                        right: 8,
                        child: Row(
                          children: [
                            IconButton(
                              onPressed: () => _archive(habit),
                              icon: Icon(
                                habit.archived
                                    ? Icons.unarchive_outlined
                                    : Icons.archive_outlined,
                                color: headerIcon,
                              ),
                            ),
                            IconButton(
                              onPressed: () => _edit(habit),
                              icon: Icon(
                                Icons.edit_outlined,
                                color: headerIcon,
                              ),
                            ),
                          ],
                        ),
                      ),
                    ],
                  ),
                  Padding(
                    padding: const EdgeInsets.fromLTRB(16, 16, 16, 0),
                    child: ReorderableListView(
                      shrinkWrap: true,
                      physics: const NeverScrollableScrollPhysics(),
                      buildDefaultDragHandles: false,
                      proxyDecorator: liftProxy,
                      onReorderItem: (oldIndex, newIndex) =>
                          _reorder(order, oldIndex, newIndex),
                      children: [
                        for (var index = 0; index < order.length; index++)
                          KeyedSubtree(
                            key: ValueKey(order[index]),
                            child: _card(
                              tintEmpty: tintEmpty,
                              id: order[index],
                              index: index,
                              habit: habit,
                              report: report,
                              notes: noteRows,
                              color: color,
                              showNumbers: showNumbers,
                              weekStart: weekStart,
                              today: today,
                            ),
                          ),
                      ],
                    ),
                  ),
                ],
              ),
            ),
            Positioned(
              top: 0,
              left: 0,
              right: 0,
              height: statusTop,
              child: ColoredBox(color: color),
            ),
          ],
        ),
      ),
    );
  }

  Widget _card({
    required String id,
    required int index,
    required HabitCardData habit,
    required HabitReport report,
    required List<HabitNote> notes,
    required Color color,
    required bool showNumbers,
    required bool tintEmpty,
    required int weekStart,
    required DateTime today,
  }) {
    final week = startOfWeek(_weekFocus, weekStart);
    final nextWeek = week.add(const Duration(days: 7));
    final month = DateTime(_visibleMonth.year, _visibleMonth.month);
    switch (id) {
      case 'milestone':
        final streaks = streakFacts(
          counts: habit.counts,
          target: habit.target,
          startDay: habit.startDay,
          today: today,
          endDay: habit.endDay,
        );
        return MilestoneCard(
          current: streaks.current,
          best: streaks.best,
          color: color,
          index: index,
        );
      case 'period':
        return PeriodCard(facts: report.period, color: color, index: index);
      case 'week':
        return WeekCard(
          stats: report.week,
          counts: report.weekCounts,
          target: habit.target,
          week: week,
          weekStart: weekStart,
          color: color,
          index: index,
          notes: _notesBetween(notes, week, week.add(const Duration(days: 6))),
          onPrevious: () => setState(
            () => _weekFocus = _weekFocus.subtract(const Duration(days: 7)),
          ),
          onNext: nextWeek.isAfter(today)
              ? null
              : () => setState(
                  () => _weekFocus = _weekFocus.add(const Duration(days: 7)),
                ),
          goalLine: habit.periodKind == 'week' && habit.periodTarget > 0
              ? '周期目标 ${report.week.metDays}/${habit.periodTarget}'
              : null,
        );
      case 'month':
        return MonthCard(
          month: _visibleMonth,
          stats: report.month,
          color: color,
          index: index,
          notes: _notesBetween(
            notes,
            month,
            DateTime(month.year, month.month + 1, 0),
          ),
          onPrevious: () => setState(
            () => _visibleMonth = DateTime(
              _visibleMonth.year,
              _visibleMonth.month - 1,
            ),
          ),
          onNext:
              DateTime(
                _visibleMonth.year,
                _visibleMonth.month + 1,
              ).isAfter(today)
              ? null
              : () => setState(
                  () => _visibleMonth = DateTime(
                    _visibleMonth.year,
                    _visibleMonth.month + 1,
                  ),
                ),
          goalLine: habit.periodKind == 'month' && habit.periodTarget > 0
              ? '周期目标 ${report.month.metDays}/${habit.periodTarget}'
              : null,
          calendar: _MonthGrid(
            month: _visibleMonth,
            startDay: habit.startDay,
            endDay: habit.endDay,
            weekStart: weekStart,
            counts: habit.counts,
            target: habit.target,
            color: color,
            showNumbers: showNumbers,
            noteDays: {for (final note in notes) note.dayKey},
            onDay: (day) => _onDay(habit, day, notes),
          ),
        );
      case 'notes':
        return NotesSummaryCard(
          counts: NoteCounts.from(notes.map((n) => n.dayKey), today),
          color: color,
          index: index,
          onOpen: () => openHabitNotes(context, habit.id),
        );
      case 'year':
        return YearCard(
          year: _year,
          stats: report.year,
          notes: notes
              .where((note) => note.dayKey.startsWith('$_year-'))
              .length,
          color: color,
          index: index,
          onPrevious:
              _year <=
                  earliestHistoryYear(
                    today: today,
                    startDay: habit.startDay,
                    checkDays: habit.counts.keys,
                  )
              ? null
              : () => _yearStrip.currentState?.revealYear(_year - 1),
          onNext: _year >= today.year
              ? null
              : () => _yearStrip.currentState?.revealYear(_year + 1),
          heatmap: YearHeatmap(
            key: _yearStrip,
            startDay: habit.startDay,
            endDay: habit.endDay,
            counts: habit.counts,
            target: habit.target,
            color: color,
            weekStart: weekStart,
            today: today,
            tintEmpty: tintEmpty,
            onVisibleYear: (year) {
              if (year != _year && mounted) {
                setState(() => _year = year);
              }
            },
          ),
        );
      default:
        return const SizedBox.shrink();
    }
  }

  Future<void> _reorder(List<String> order, int oldIndex, int newIndex) async {
    if (oldIndex == newIndex || _orderOverride != null) return;
    final next = [...order];
    final moved = next.removeAt(oldIndex);
    next.insert(newIndex, moved);
    setState(() => _orderOverride = next);
    try {
      await ref
          .read(habitRepositoryProvider)
          .setDetailCardOrder(widget.habitId, next);
      if (mounted) {
        setState(() => _orderOverride = null);
      }
    } catch (_) {
      if (!mounted) {
        return;
      }
      setState(() => _orderOverride = null);
      showAppNotice(context, '没有保存卡片顺序', kind: AppNoticeKind.error);
    }
  }

  Future<void> _onDay(
    HabitCardData habit,
    DateTime day,
    List<HabitNote> notes,
  ) async {
    if (_saving) {
      return;
    }
    final kind = classifyHabitDay(
      day: day,
      today: DateTime.now(),
      startDay: habit.startDay,
      endDay: habit.endDay,
    );
    if (kind == DayWrite.future) {
      showAppNotice(context, '还不能记录这一天', kind: AppNoticeKind.warning);
      return;
    }
    if (kind == DayWrite.beforeStart || kind == DayWrite.afterEnd) {
      final moveStart = kind == DayWrite.beforeStart;
      final label = '${day.year}/${day.month}/${day.day}';
      final confirmed = await showUndoCheckInDialog(
        context,
        title: moveStart ? '调整开始日期' : '调整结束日期',
        message: moveStart
            ? '所选日期早于习惯开始日期，是否将开始日期提前至 $label？'
            : '所选日期晚于习惯结束日期，是否将结束日期延长至 $label？',
        confirmText: '调整并打卡',
      );
      if (confirmed != true || !mounted) {
        return;
      }
      final outcome = await ref
          .read(homeHabitsProvider.notifier)
          .adjustBoundAndCheckIn(
            habitId: habit.id,
            day: day,
            moveStart: moveStart,
          );
      if (!mounted) {
        return;
      }
      if (outcome == null) {
        showAppNotice(context, '没有调整习惯期限', kind: AppNoticeKind.error);
      } else {
        showAppNotice(
          context,
          moveStart ? '已调整开始日期' : '已调整结束日期',
          kind: AppNoticeKind.success,
        );
      }
      return;
    }
    final count = habit.counts[localDayKey(day)] ?? 0;
    final noted = notes.any((note) => note.dayKey == localDayKey(day));
    if (count == 0 && !noted) {
      await _check(habit, day);
      return;
    }
    await showModalBottomSheet<void>(
      context: context,
      isScrollControlled: true,
      backgroundColor: AppColors.of(context).card,
      builder: (context) => _DaySheet(
        habit: habit,
        day: day,
        color: habitColor(habit.color),
        notes: notes.where((note) => note.dayKey == localDayKey(day)).toList(),
        onAdd: () => _check(habit, day),
        onClear: () => _clear(habit, day),
        onNote: (body) => _saveNote(day, body),
        onUpdate: _updateNote,
        onDelete: _deleteNote,
      ),
    );
  }

  Future<void> _check(HabitCardData habit, DateTime day) async {
    final today = DateTime.now();
    final isToday =
        day.year == today.year &&
        day.month == today.month &&
        day.day == today.day;
    final confirm = ref.read(appUiProvider).value?.confirmBackfill ?? false;
    if (!isToday && confirm) {
      final ok = await showUndoCheckInDialog(
        context,
        title: '补打卡',
        message: '确定记录 ${day.month}月${day.day}日 吗？',
        confirmText: '记录',
      );
      if (ok != true || !mounted) {
        return;
      }
    }
    setState(() => _saving = true);
    try {
      final outcome = await ref
          .read(homeHabitsProvider.notifier)
          .checkInOn(habit.id, day);
      if (outcome == null && mounted) {
        showAppNotice(context, '没有写入这一天的记录', kind: AppNoticeKind.error);
      }
    } finally {
      if (mounted) {
        setState(() => _saving = false);
      }
    }
  }

  Future<void> _clear(HabitCardData habit, DateTime day) async {
    final confirm = ref.read(appUiProvider).value?.confirmUndo ?? true;
    if (confirm) {
      final confirmed = await showUndoCheckInDialog(
        context,
        title: '取消打卡',
        message: '确定取消该日期的全部打卡记录吗？',
      );
      if (confirmed != true || !mounted) {
        return;
      }
    }
    setState(() => _saving = true);
    try {
      final wrote = await ref
          .read(homeHabitsProvider.notifier)
          .clearDay(habit.id, day);
      if (!wrote && mounted) {
        showAppNotice(context, '没有清除这一天的记录', kind: AppNoticeKind.error);
      }
    } finally {
      if (mounted) {
        setState(() => _saving = false);
      }
    }
  }

  Future<void> _saveNote(DateTime day, String body) async {
    final text = body.trim();
    if (text.isEmpty) {
      return;
    }
    await ref
        .read(habitRepositoryProvider)
        .addNote(habitId: widget.habitId, dayKey: localDayKey(day), body: text);
    ref.invalidate(habitNotesProvider(widget.habitId));
  }

  Future<void> _updateNote(int id, String body) async {
    await ref.read(habitRepositoryProvider).updateNote(id, body.trim());
    ref.invalidate(habitNotesProvider(widget.habitId));
  }

  Future<void> _deleteNote(int id) async {
    await ref.read(habitRepositoryProvider).deleteNote(id);
    ref.invalidate(habitNotesProvider(widget.habitId));
  }

  Future<void> _delete(HabitCardData habit) async {
    if (_deleting) return;
    setState(() => _deleting = true);
    final first = await showDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text('是否删除当前习惯？'),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context, false),
            child: const Text('取消'),
          ),
          TextButton(
            onPressed: () => Navigator.pop(context, true),
            child: const Text('继续'),
          ),
        ],
      ),
    );
    if (first != true || !mounted) {
      if (mounted) setState(() => _deleting = false);
      return;
    }
    final second = await showDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text('确认删除？'),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context, false),
            child: const Text('取消'),
          ),
          FilledButton(
            style: FilledButton.styleFrom(
              backgroundColor: Theme.of(context).colorScheme.error,
            ),
            onPressed: () => Navigator.pop(context, true),
            child: const Text('删除'),
          ),
        ],
      ),
    );
    if (second != true || !mounted) {
      if (mounted) setState(() => _deleting = false);
      return;
    }
    try {
      await ref.read(habitRepositoryProvider).deleteHabit(habit.id);
      if (!mounted) return;
      Navigator.of(context).pop();
      ref.invalidate(homeHabitsProvider);
    } catch (_) {
      if (!mounted) return;
      showAppNotice(context, '删除失败，习惯仍保留', kind: AppNoticeKind.error);
      setState(() => _deleting = false);
    }
  }

  Future<void> _archive(HabitCardData habit) async {
    final restoring = habit.archived;
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
        title: Text(restoring ? '恢复习惯' : '归档'),
        content: Text(restoring ? '恢复后会回到首页。打卡记录保留。' : '确定要归档这个习惯吗？'),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context, false),
            child: const Text('取消'),
          ),
          FilledButton(
            onPressed: () => Navigator.pop(context, true),
            child: const Text('确定'),
          ),
        ],
      ),
    );
    if (confirmed != true || !mounted) {
      return;
    }
    await ref.read(habitRepositoryProvider).setArchived(habit.id, !restoring);
    ref.invalidate(homeHabitsProvider);
    if (!mounted) {
      return;
    }
    showAppNotice(
      context,
      restoring ? '已恢复' : '已归档',
      kind: AppNoticeKind.success,
    );
    Navigator.of(context).pop();
  }

  Future<void> _edit(HabitCardData habit) async {
    final draft = await showHabitForm(context, habit: habit);
    if (draft == null || !mounted) {
      return;
    }
    await ref
        .read(habitRepositoryProvider)
        .updateHabit(
          id: habit.id,
          name: draft.name,
          description: draft.description,
          emoji: draft.emoji,
          dailyTarget: draft.dailyTarget,
          periodKind: draft.periodKind,
          periodTarget: draft.periodTarget,
          categoryId: draft.categoryId,
          startDay: draft.startDay,
          endDay: draft.endDay,
          color: draft.color,
        );
    ref.invalidate(homeHabitsProvider);
    if (mounted) {
      showAppNotice(context, '已保存', kind: AppNoticeKind.success);
    }
  }

  int _notesBetween(List<HabitNote> notes, DateTime from, DateTime to) {
    final first = localDayKey(from);
    final last = localDayKey(to);
    return notes
        .where(
          (note) =>
              note.dayKey.compareTo(first) >= 0 &&
              note.dayKey.compareTo(last) <= 0,
        )
        .length;
  }
}

final habitNotesProvider = StreamProvider.family<List<HabitNote>, int>((
  ref,
  habitId,
) {
  return ref.watch(habitRepositoryProvider).watchNotesFor(habitId);
});

class _MonthGrid extends StatelessWidget {
  const _MonthGrid({
    required this.month,
    required this.startDay,
    required this.endDay,
    required this.weekStart,
    required this.counts,
    required this.target,
    required this.color,
    required this.showNumbers,
    required this.noteDays,
    required this.onDay,
  });

  final DateTime month;
  final DateTime startDay;
  final DateTime? endDay;
  final int weekStart;
  final Map<String, int> counts;
  final int target;
  final Color color;
  final bool showNumbers;
  final Set<String> noteDays;
  final ValueChanged<DateTime> onDay;

  @override
  Widget build(BuildContext context) {
    final first = DateTime(month.year, month.month);
    final days = DateTime(month.year, month.month + 1, 0).day;
    final leading = weekdayRow(first, weekStart);
    final today = DateTime.now();
    return Column(
      children: [
        Row(
          children: [
            for (var index = 0; index < 7; index++)
              Expanded(
                child: Center(
                  child: Text(
                    _weekdayLabels(weekStart)[index],
                    style: const TextStyle(
                      fontSize: 12,
                      color: Color(0xFF8E8E93),
                    ),
                  ),
                ),
              ),
          ],
        ),
        const SizedBox(height: 8),
        GridView.count(
          crossAxisCount: 7,
          shrinkWrap: true,
          physics: const NeverScrollableScrollPhysics(),
          mainAxisSpacing: 6,
          padding: EdgeInsets.zero,
          children: [
            for (var index = 0; index < leading; index++)
              const SizedBox.shrink(),
            for (var day = 1; day <= days; day++)
              _DayCell(
                day: DateTime(month.year, month.month, day),
                count:
                    counts[localDayKey(
                      DateTime(month.year, month.month, day),
                    )] ??
                    0,
                target: target,
                color: color,
                showNumbers: showNumbers,
                noted: noteDays.contains(
                  localDayKey(DateTime(month.year, month.month, day)),
                ),
                today: _isToday(today, DateTime(month.year, month.month, day)),
                outside: isOutsideHabitDay(
                  day: DateTime(month.year, month.month, day),
                  startDay: startDay,
                  endDay: endDay,
                ),
                onTap: () => onDay(DateTime(month.year, month.month, day)),
              ),
          ],
        ),
      ],
    );
  }
}

class _DayCell extends StatelessWidget {
  const _DayCell({
    required this.day,
    required this.count,
    required this.target,
    required this.color,
    required this.showNumbers,
    required this.noted,
    required this.today,
    required this.outside,
    required this.onTap,
  });

  final DateTime day;
  final int count;
  final int target;
  final Color color;
  final bool showNumbers;
  final bool noted;
  final bool today;
  final bool outside;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final excess = checkNumberBadge(count, visible: showNumbers);
    final progress = dayRingProgress(count, target);
    final strong = progress >= 0.6;
    return Semantics(
      button: true,
      label: '${day.day}日，打卡$count次',
      child: GestureDetector(
        behavior: HitTestBehavior.opaque,
        onTap: onTap,
        child: SizedBox(
          height: 40,
          child: Stack(
            clipBehavior: Clip.none,
            children: [
              Positioned.fill(
                child: DayRingBackdrop(
                  count: count,
                  target: target,
                  color: monthRingColor(
                    outside: outside,
                    count: count,
                    habit: color,
                    brightness: Theme.of(context).brightness,
                  ),
                  today: today,
                  todayColor: color,
                ),
              ),
              Center(
                child: Text(
                  '${day.day}',
                  style: TextStyle(
                    fontSize: 14,
                    height: 1,
                    fontWeight: strong ? FontWeight.w500 : FontWeight.w400,
                    color: AppColors.of(context).ink,
                  ),
                ),
              ),
              if (noted)
                Positioned(
                  left: 0,
                  right: 0,
                  top: noteDotTop,
                  child: Center(
                    child: Container(
                      width: noteDotExtent,
                      height: noteDotExtent,
                      decoration: BoxDecoration(
                        color: color.withValues(alpha: 0.8),
                        shape: BoxShape.circle,
                      ),
                    ),
                  ),
                ),
              if (excess != null)
                Positioned(
                  top: 0,
                  right: 0,
                  child: Container(
                    padding: const EdgeInsets.symmetric(
                      horizontal: 3,
                      vertical: 1,
                    ),
                    decoration: BoxDecoration(
                      color: color,
                      borderRadius: BorderRadius.circular(6),
                    ),
                    child: Text(
                      '$excess',
                      style: const TextStyle(
                        fontSize: 8,
                        height: 1.1,
                        fontWeight: FontWeight.w700,
                        color: Colors.white,
                      ),
                    ),
                  ),
                ),
            ],
          ),
        ),
      ),
    );
  }
}

class _DaySheet extends StatefulWidget {
  const _DaySheet({
    required this.habit,
    required this.day,
    required this.color,
    required this.notes,
    required this.onAdd,
    required this.onClear,
    required this.onNote,
    required this.onUpdate,
    required this.onDelete,
  });

  final HabitCardData habit;
  final DateTime day;
  final Color color;
  final List<HabitNote> notes;
  final Future<void> Function() onAdd;
  final Future<void> Function() onClear;
  final Future<void> Function(String body) onNote;
  final Future<void> Function(int id, String body) onUpdate;
  final Future<void> Function(int id) onDelete;

  @override
  State<_DaySheet> createState() => _DaySheetState();
}

class _DaySheetState extends State<_DaySheet> {
  final _note = TextEditingController();
  int? _editing;
  bool _saving = false;

  @override
  void dispose() {
    _note.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final count = widget.habit.counts[localDayKey(widget.day)] ?? 0;
    return KeyboardLift(
      child: Padding(
        padding: const EdgeInsets.fromLTRB(20, 16, 20, 16),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Row(
              children: [
                Expanded(
                  child: Text(
                    '${widget.day.month}月${widget.day.day}日',
                    style: const TextStyle(
                      fontSize: 19,
                      fontWeight: FontWeight.w700,
                    ),
                  ),
                ),
                Text(
                  '$count/${widget.habit.target}',
                  style: const TextStyle(
                    fontSize: 15,
                    color: Color(0xFF8E8E93),
                  ),
                ),
              ],
            ),
            const SizedBox(height: 14),
            FilledButton(
              style: FilledButton.styleFrom(backgroundColor: widget.color),
              onPressed: () async {
                await widget.onAdd();
                if (context.mounted) {
                  Navigator.of(context).pop();
                }
              },
              child: Text(count == 0 ? '记一次' : '再记一次'),
            ),
            TextButton(
              onPressed: () async {
                Navigator.of(context).pop();
                await widget.onClear();
              },
              child: const Text('取消打卡'),
            ),
            if (widget.notes.isNotEmpty) ...[
              const SizedBox(height: 8),
              for (final note in widget.notes)
                Row(
                  children: [
                    Expanded(
                      child: Text(
                        note.body,
                        style: const TextStyle(fontSize: 13),
                      ),
                    ),
                    TextButton(
                      onPressed: () => setState(() {
                        _editing = note.id;
                        _note.text = note.body;
                      }),
                      child: const Text('修改'),
                    ),
                    TextButton(
                      onPressed: () async {
                        final confirmed = await showUndoCheckInDialog(
                          context,
                          title: '删除小记',
                          message: '只删除这条小记，打卡记录保留。',
                          confirmText: '删除',
                        );
                        if (confirmed == true) {
                          await widget.onDelete(note.id);
                          if (mounted && _editing == note.id) {
                            setState(() {
                              _editing = null;
                              _note.clear();
                            });
                          }
                        }
                      },
                      child: const Text('删除'),
                    ),
                  ],
                ),
            ],
            Row(
              children: [
                Expanded(
                  child: TextField(
                    controller: _note,
                    decoration: const InputDecoration(hintText: '小记'),
                  ),
                ),
                TextButton(
                  onPressed: _saving
                      ? null
                      : () async {
                          final text = _note.text.trim();
                          if (text.isEmpty) {
                            return;
                          }
                          setState(() => _saving = true);
                          try {
                            final editing = _editing;
                            if (editing == null) {
                              await widget.onNote(text);
                            } else {
                              await widget.onUpdate(editing, text);
                            }
                            if (context.mounted) {
                              Navigator.of(context).pop();
                            }
                          } catch (_) {
                            if (context.mounted) {
                              showAppNotice(
                                context,
                                '没有保存小记',
                                kind: AppNoticeKind.error,
                              );
                            }
                          } finally {
                            if (mounted) {
                              setState(() => _saving = false);
                            }
                          }
                        },
                  child: const Text('保存'),
                ),
              ],
            ),
          ],
        ),
      ),
    );
  }
}

List<String> _weekdayLabels(int weekStart) {
  const names = ['一', '二', '三', '四', '五', '六', '日'];
  return [
    for (var index = 0; index < 7; index++) names[(weekStart - 1 + index) % 7],
  ];
}

bool _isToday(DateTime today, DateTime day) {
  return today.year == day.year &&
      today.month == day.month &&
      today.day == day.day;
}

String _short(DateTime day) => '${day.year}/${day.month}/${day.day}';
