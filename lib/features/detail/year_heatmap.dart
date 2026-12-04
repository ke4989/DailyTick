import 'package:habitdone/domain/check_in.dart';
import 'package:habitdone/domain/heatmap_color.dart';
import 'package:habitdone/domain/home_board.dart';
import 'package:habitdone/features/common/year_cell_marks.dart';
import 'package:habitdone/theme/motion.dart';
import 'package:material_ui/material_ui.dart';

const double yearCellGap = 3;
const double yearMonthHeight = 16;
const double yearLabelWidth = 22;
const int yearVisibleWeeks = 18;

/// Weekday rows stay fixed. Week columns scroll across months and years.
class YearHeatmap extends StatefulWidget {
  const YearHeatmap({
    required this.startDay,
    required this.endDay,
    required this.counts,
    required this.target,
    required this.color,
    required this.weekStart,
    required this.today,
    required this.onVisibleYear,
    this.tintEmpty = true,
    super.key,
  });

  final DateTime startDay;
  final DateTime? endDay;
  final Map<String, int> counts;
  final int target;
  final Color color;
  final int weekStart;
  final DateTime today;
  final ValueChanged<int> onVisibleYear;
  final bool tintEmpty;

  @override
  State<YearHeatmap> createState() => YearHeatmapState();
}

class YearHeatmapState extends State<YearHeatmap> {
  final ScrollController _scroll = ScrollController();
  HistoryGrid? _grid;
  double _pitch = 1;
  int? _reportedYear;

  @override
  void initState() {
    super.initState();
    _scroll.addListener(_reportYear);
  }

  @override
  void didUpdateWidget(YearHeatmap oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.weekStart != widget.weekStart && _scroll.hasClients) {
      _scroll.jumpTo(0);
    }
  }

  @override
  void dispose() {
    _scroll.removeListener(_reportYear);
    _scroll.dispose();
    super.dispose();
  }

  void revealYear(int year) {
    final grid = _grid;
    if (grid == null || !_scroll.hasClients || _pitch <= 0) {
      return;
    }
    final column = historyYearColumn(grid, year);
    final offset = (grid.weeks - 1 - column) * _pitch;
    final max = _scroll.position.maxScrollExtent;
    _scroll.animateTo(
      offset.clamp(0, max),
      duration: const Duration(milliseconds: 280),
      curve: motionCurve,
    );
  }

  void _reportYear() {
    final grid = _grid;
    if (grid == null || !_scroll.hasClients || _pitch <= 0) {
      return;
    }
    final right = grid.weeks - 1 - (_scroll.offset / _pitch).floor();
    final year = historyVisibleYear(grid, right);
    if (year == _reportedYear) {
      return;
    }
    _reportedYear = year;
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (mounted) {
        widget.onVisibleYear(year);
      }
    });
    WidgetsBinding.instance.ensureVisualUpdate();
  }

  @override
  Widget build(BuildContext context) {
    final grid = detailHistoryGrid(
      today: widget.today,
      startDay: widget.startDay,
      weekStart: widget.weekStart,
      checkDays: widget.counts.keys,
    );
    final previous = _grid;
    _grid = grid;
    if (previous?.firstWeek != grid.firstWeek ||
        previous?.weeks != grid.weeks) {
      WidgetsBinding.instance.addPostFrameCallback((_) {
        if (mounted) _reportYear();
      });
    }
    final marks = historyMonthMarks(grid);
    return LayoutBuilder(
      builder: (context, constraints) {
        final gridWidth = constraints.maxWidth - yearLabelWidth;
        final cell = (gridWidth - yearCellGap * (yearVisibleWeeks - 1)) / yearVisibleWeeks;
        final pitch = cell + yearCellGap;
        _pitch = pitch;
        final contentWidth = grid.weeks * pitch - yearCellGap;
        final height = yearMonthHeight + cell * 7 + yearCellGap * 6;
        return SizedBox(
          height: height,
          child: Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              SizedBox(
                width: yearLabelWidth,
                height: height,
                child: Column(
                  children: [
                    const SizedBox(height: yearMonthHeight),
                    for (var row = 0; row < 7; row++)
                      SizedBox(
                        height: row == 6 ? cell : pitch,
                        child: Align(
                          alignment: Alignment.topCenter,
                          child: SizedBox(
                            height: cell,
                            child: Center(
                              child: Text(
                                _weekdayLabel(widget.weekStart, row),
                                style: const TextStyle(fontSize: 10, color: Color(0xFF8E8E93)),
                              ),
                            ),
                          ),
                        ),
                      ),
                  ],
                ),
              ),
              Expanded(
                child: SingleChildScrollView(
                  controller: _scroll,
                  scrollDirection: Axis.horizontal,
                  reverse: true,
                  primary: false,
                  physics: const ClampingScrollPhysics(),
                  child: CustomPaint(
                    size: Size(contentWidth, height),
                    painter: YearHeatmapPainter(
                      grid: grid,
                      marks: marks,
                      cell: cell,
                      gap: yearCellGap,
                      monthHeight: yearMonthHeight,
                      counts: widget.counts,
                      target: widget.target,
                      color: widget.color,
                      startDay: widget.startDay,
                      endDay: widget.endDay,
                      today: widget.today,
                      tintEmpty: widget.tintEmpty,
                      brightness: Theme.of(context).brightness,
                    ),
                  ),
                ),
              ),
            ],
          ),
        );
      },
    );
  }
}

class YearHeatmapPainter extends CustomPainter {
  YearHeatmapPainter({
    required this.grid,
    required this.marks,
    required this.cell,
    required this.gap,
    required this.monthHeight,
    required this.counts,
    required this.target,
    required this.color,
    required this.startDay,
    required this.endDay,
    required this.today,
    required this.tintEmpty,
    required this.brightness,
  });

  final HistoryGrid grid;
  final List<({int column, int month, int year})> marks;
  final double cell;
  final double gap;
  final double monthHeight;
  final Map<String, int> counts;
  final int target;
  final Color color;
  final DateTime startDay;
  final DateTime? endDay;
  final DateTime today;
  final bool tintEmpty;
  final Brightness brightness;

  @override
  void paint(Canvas canvas, Size size) {
    final pitch = cell + gap;
    final radius = Radius.circular(cell * 0.28);
    final todayOnly = DateTime(today.year, today.month, today.day);
    final start = DateTime(startDay.year, startDay.month, startDay.day);
    final end = endDay == null ? null : DateTime(endDay!.year, endDay!.month, endDay!.day);
    for (var column = 0; column < grid.weeks; column++) {
      for (var row = 0; row < 7; row++) {
        final day = grid.dayAt(column, row);
        final outside = isOutsideHabitDay(day: day, startDay: start, endDay: end);
        final future = !outside && day.isAfter(todayOnly);
        final cellRect = Rect.fromLTWH(column * pitch, monthHeight + row * pitch, cell, cell);
        final style = yearCellStyle(
          outside: outside,
          future: future,
          count: counts[localDayKey(day)] ?? 0,
          target: target,
          habit: color,
          tintEmpty: tintEmpty,
          colorCompleted: true,
          brightness: brightness,
        );
        canvas.drawRRect(
          RRect.fromRectAndRadius(cellRect, radius),
          Paint()..color = style.color,
        );
        paintYearCellMarks(
          canvas,
          cell: cellRect,
          day: day,
          style: style,
          brightness: brightness,
          showFirstDay: true,
        );
        if (DateUtils.isSameDay(day, todayOnly) && !outside) {
          canvas.drawRRect(
            RRect.fromRectAndRadius(cellRect, Radius.circular(cell * 0.22)).deflate(0.6),
            Paint()
              ..style = PaintingStyle.stroke
              ..strokeWidth = 1.3
              ..color = color,
          );
        }
      }
    }
    var previousRight = -100.0;
    for (final mark in marks) {
      final label = mark.month == 1 ? '${mark.year}' : '${mark.month}月';
      final painter = TextPainter(
        text: TextSpan(
          text: label,
          style: const TextStyle(fontSize: 10, color: Color(0xFF8E8E93)),
        ),
        textDirection: TextDirection.ltr,
      )..layout();
      final x = mark.column * pitch;
      if (x < previousRight + 4) {
        continue;
      }
      painter.paint(canvas, Offset(x, (monthHeight - painter.height) / 2));
      previousRight = x + painter.width;
    }
  }

  @override
  bool shouldRepaint(covariant YearHeatmapPainter old) {
    return old.counts != counts ||
        old.color != color ||
        old.target != target ||
        old.grid.weeks != grid.weeks ||
        old.grid.firstWeek != grid.firstWeek ||
        old.cell != cell ||
        old.tintEmpty != tintEmpty ||
        old.brightness != brightness ||
        old.startDay != startDay ||
        old.endDay != endDay ||
        old.today != today;
  }
}

String _weekdayLabel(int weekStart, int row) {
  const names = ['一', '二', '三', '四', '五', '六', '日'];
  return names[(weekStart - 1 + row) % 7];
}
