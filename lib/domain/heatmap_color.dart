import 'package:habitdone/theme/app_theme.dart';
import 'package:material_ui/material_ui.dart';

/// Empty cells stay pale. Color follows min(count / target, 1): counts past
/// the target stay at the full habit color. The pale mix is provisional.
const double heatmapEmptyStrength = 0.16;

double heatmapProgress(int count, int target) {
  if (target <= 0 || count <= 0) {
    return 0;
  }
  return (count / target).clamp(0.0, 1.0);
}

double heatmapFillStrength(int count, int target) {
  final progress = heatmapProgress(count, target);
  return heatmapEmptyStrength + (1 - heatmapEmptyStrength) * progress;
}

const Color heatmapOutsideLight = Color(0xFFE6E6EA);
const Color heatmapOutsideDark = Color(0xFF3C3C42);
const Color heatmapDashLight = Color(0xFF8E8E93);
const Color heatmapDashDark = Color(0xFF9AA3A8);

class YearCellStyle {
  const YearCellStyle({required this.color, this.dashColor});

  final Color color;
  final Color? dashColor;
  bool get dash => dashColor != null;
}

/// Days before the start, or after a finite end, are gray with a dash.
/// That mark does not follow the empty-cell theme. A future day inside the
/// span is not outside the habit.
YearCellStyle yearCellStyle({
  required bool outside,
  required bool future,
  required int count,
  required int target,
  required Color habit,
  required bool tintEmpty,
  required bool colorCompleted,
  required Brightness brightness,
}) {
  if (outside) {
    return YearCellStyle(
      color: brightness == Brightness.dark
          ? heatmapOutsideDark
          : heatmapOutsideLight,
      dashColor: count > 0
          ? historyRecordDashColor(habit, brightness)
          : yearDashColor(brightness),
    );
  }
  return YearCellStyle(
    color: heatmapCellColor(
      inRange: !future,
      count: future ? 0 : count,
      target: target,
      habit: habit,
      tintEmpty: tintEmpty,
      colorCompleted: colorCompleted,
      brightness: brightness,
      fadeOutside: future,
    ),
  );
}

Color yearDashColor(Brightness brightness) {
  final color = brightness == Brightness.dark ? heatmapDashDark : heatmapDashLight;
  return color.withValues(alpha: 0.42);
}

/// Centered in the year cell. The size follows the cell, not the month grid.
Rect outsideDashRect(Rect cell) {
  final thickness = (cell.shortestSide * 0.1)
      .clamp(0.5, 2.0)
      .clamp(0.0, cell.shortestSide * 0.25);
  return Rect.fromCenter(
    center: cell.center,
    width: cell.width * 0.42,
    height: thickness,
  );
}

class YearCellMarks {
  const YearCellMarks({this.firstDay, this.dash, this.fontSize = 0});
  final Rect? firstDay;
  final Rect? dash;
  final double fontSize;
}

/// Split the first-day glyph above a small dash. Below 8 logical pixels the
/// numeral takes priority and the dash is omitted, never drawn over the glyph.
YearCellMarks yearCellMarks(
  Rect cell, {
  required int dayOfMonth,
  required bool outside,
  bool showFirstDay = true,
}) {
  if (!showFirstDay || dayOfMonth != 1) {
    return YearCellMarks(dash: outside ? outsideDashRect(cell) : null);
  }
  final split = outside && cell.shortestSide >= 8;
  return YearCellMarks(
    firstDay: split
        ? Rect.fromLTWH(cell.left, cell.top, cell.width, cell.height * 0.7)
        : cell,
    fontSize: cell.shortestSide * (split ? 0.64 : 0.72),
    dash: split
        ? Rect.fromCenter(
            center: Offset(cell.center.dx, cell.top + cell.height * 0.85),
            width: cell.width * 0.3,
            height: outsideDashRect(cell).height * 0.7,
          )
        : null,
  );
}

/// Unchecked days inside the habit use the pale habit color or a neutral gray.
/// Days before the start keep the lighter outside treatment.
Color heatmapCellColor({
  required bool inRange,
  required int count,
  required int target,
  required Color habit,
  required bool tintEmpty,
  required bool colorCompleted,
  required Brightness brightness,
  bool fadeOutside = false,
}) {
  final gray = brightness == Brightness.dark ? const Color(0xFF3C3C42) : const Color(0xFFE6E6EA);
  Color empty(double strength) => tintEmpty ? habitTint(habit, strength) : gray;
  if (!inRange) {
    final outside = empty(fadeOutside ? heatmapEmptyStrength : 0.14);
    return fadeOutside ? outside.withValues(alpha: 0.45) : outside;
  }
  if (count > 0 && colorCompleted) {
    return habitTint(habit, heatmapFillStrength(count, target));
  }
  if (!colorCompleted) {
    return empty(0.14);
  }
  return empty(heatmapEmptyStrength);
}
