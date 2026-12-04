import 'package:habitdone/domain/heatmap_color.dart';
import 'package:habitdone/domain/home_board.dart';
import 'package:habitdone/features/common/year_cell_marks.dart';
import 'package:material_ui/material_ui.dart';

/// Home strip. The viewport still fits [heatmapWeekColumns]; older weeks
/// sit to the left and scroll without changing the card height.
class HabitHeatmap extends StatefulWidget {
  const HabitHeatmap({
    required this.today,
    required this.startDay,
    required this.endDay,
    required this.counts,
    required this.target,
    required this.color,
    required this.weekStart,
    this.tintEmpty = true,
    this.colorCompleted = true,
    super.key,
  });

  final DateTime today;
  final DateTime startDay;
  final DateTime? endDay;
  final Map<String, int> counts;
  final int target;
  final Color color;
  final int weekStart;
  final bool tintEmpty;
  final bool colorCompleted;

  @override
  State<HabitHeatmap> createState() => _HabitHeatmapState();
}

class _HabitHeatmapState extends State<HabitHeatmap> {
  final ScrollController _scroll = ScrollController();

  @override
  void didUpdateWidget(HabitHeatmap oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.weekStart != widget.weekStart && _scroll.hasClients) {
      _scroll.jumpTo(0);
    }
  }

  @override
  void dispose() {
    _scroll.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final columns = buildHeatmapHistory(
      today: widget.today,
      startDay: widget.startDay,
      endDay: widget.endDay,
      counts: widget.counts,
      weekStart: widget.weekStart,
    );
    return LayoutBuilder(
      builder: (context, constraints) {
        const gap = 3.0;
        final cell =
            (constraints.maxWidth - gap * (heatmapWeekColumns - 1)) / heatmapWeekColumns;
        final pitch = cell + gap;
        final height = cell * 7 + gap * 6;
        final width = columns.length * pitch - gap;
        return SizedBox(
          height: height,
          child: SingleChildScrollView(
            controller: _scroll,
            scrollDirection: Axis.horizontal,
            reverse: true,
            primary: false,
            physics: const ClampingScrollPhysics(),
            child: CustomPaint(
              size: Size(width, height),
              painter: _HeatmapPainter(
                columns: columns,
                cell: cell,
                gap: gap,
                target: widget.target,
                color: widget.color,
                tintEmpty: widget.tintEmpty,
                colorCompleted: widget.colorCompleted,
                brightness: Theme.of(context).brightness,
              ),
            ),
          ),
        );
      },
    );
  }
}

class _HeatmapPainter extends CustomPainter {
  _HeatmapPainter({
    required this.columns,
    required this.cell,
    required this.gap,
    required this.target,
    required this.color,
    required this.tintEmpty,
    required this.colorCompleted,
    required this.brightness,
  });

  final List<List<HeatmapCell>> columns;
  final double cell;
  final double gap;
  final int target;
  final Color color;
  final bool tintEmpty;
  final bool colorCompleted;
  final Brightness brightness;

  @override
  void paint(Canvas canvas, Size size) {
    final radius = Radius.circular(cell * 0.22);
    final pitch = cell + gap;
    for (var column = 0; column < columns.length; column++) {
      for (var row = 0; row < columns[column].length; row++) {
        final item = columns[column][row];
        final rect = RRect.fromRectAndRadius(
          Rect.fromLTWH(column * pitch, row * pitch, cell, cell),
          radius,
        );
        final style = yearCellStyle(
          outside: !item.inRange,
          future: false,
          count: item.count,
          target: target,
          habit: color,
          tintEmpty: tintEmpty,
          colorCompleted: colorCompleted,
          brightness: brightness,
        );
        canvas.drawRRect(rect, Paint()..color = style.color);
        paintYearCellMarks(
          canvas,
          cell: rect.outerRect,
          day: item.day,
          style: style,
          brightness: brightness,
          showFirstDay: false,
        );
        if (item.isToday && item.inRange) {
          canvas.drawRRect(
            rect.deflate(0.6),
            Paint()
              ..style = PaintingStyle.stroke
              ..strokeWidth = 1.3
              ..color = color,
          );
        }
      }
    }
  }

  @override
  bool shouldRepaint(covariant _HeatmapPainter oldDelegate) {
    return oldDelegate.columns != columns ||
        oldDelegate.color != color ||
        oldDelegate.target != target ||
        oldDelegate.cell != cell ||
        oldDelegate.tintEmpty != tintEmpty ||
        oldDelegate.colorCompleted != colorCompleted ||
        oldDelegate.brightness != brightness;
  }
}
