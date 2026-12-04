import 'package:habitdone/domain/app_ui.dart';
import 'package:habitdone/domain/check_in.dart';
import 'package:habitdone/domain/home_board.dart';
import 'package:material_ui/material_ui.dart';

class WeekBoard extends StatelessWidget {
  const WeekBoard({
    required this.today,
    required this.weekStart,
    required this.counts,
    required this.target,
    required this.color,
    required this.ui,
    required this.startDay,
    required this.endDay,
    super.key,
  });

  final DateTime today;
  final int weekStart;
  final Map<String, int> counts;
  final int target;
  final Color color;
  final AppUi ui;
  final DateTime startDay;
  final DateTime? endDay;

  @override
  Widget build(BuildContext context) {
    final first = startOfWeek(today, weekStart);
    final empty = Theme.of(context).brightness == Brightness.dark ? const Color(0xFF2A2E32) : const Color(0xFFF2F2F4);
    return Row(
      mainAxisAlignment: MainAxisAlignment.spaceBetween,
      children: [
        for (var index = 0; index < 7; index++)
          _cell(first.add(Duration(days: index)), empty),
      ],
    );
  }

  Widget _cell(DateTime day, Color empty) {
    final key = localDayKey(day);
    final count = counts[key] ?? 0;
    final open = !day.isBefore(DateTime(startDay.year, startDay.month, startDay.day)) &&
        (endDay == null || !day.isAfter(DateTime(endDay!.year, endDay!.month, endDay!.day)));
    final done = open && count >= target && count > 0;
    final todayCell = localDayKey(today) == key;
    final round = done ? ui.weekDoneRound : ui.weekEmptyRound;
    final large = (done && ui.weekDoneLarge) || (todayCell && ui.weekTodayLarge);
    final size = large ? 36.0 : 28.0;
    final mark = !open || ui.weekLabel == 'none'
        ? ''
        : ui.weekLabel == 'date'
        ? '${day.day}'
        : const ['一', '二', '三', '四', '五', '六', '日'][day.weekday - 1];
    final filled = done && ui.weekCompleteBackground;
    return Container(
      width: size,
      height: size,
      alignment: Alignment.center,
      decoration: BoxDecoration(
        color: filled ? color : empty,
        borderRadius: BorderRadius.circular(round ? size : 6),
      ),
      child: done && ui.weekDoneIcon
          ? Icon(Icons.check, size: large ? 18 : 14, color: filled ? Colors.white : color)
          : Text(mark, style: const TextStyle(fontSize: 11)),
    );
  }
}
