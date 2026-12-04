import 'package:habitdone/domain/heatmap_color.dart';
import 'package:habitdone/theme/app_theme.dart';
import 'package:material_ui/material_ui.dart';

/// Shared by home, detail and the personalization preview. This only paints
/// marks inside the existing cell; its background and count are unchanged.
void paintYearCellMarks(
  Canvas canvas, {
  required Rect cell,
  required DateTime day,
  required YearCellStyle style,
  required Brightness brightness,
  required bool showFirstDay,
}) {
  final marks = yearCellMarks(
    cell,
    dayOfMonth: day.day,
    outside: style.dash,
    showFirstDay: showFirstDay,
  );
  canvas.save();
  canvas.clipRect(cell);
  final dash = marks.dash;
  if (dash != null) {
    canvas.drawRRect(
      RRect.fromRectAndRadius(dash, Radius.circular(dash.height / 2)),
      Paint()..color = style.dashColor!,
    );
  }
  final number = marks.firstDay;
  if (number != null) {
    final painter = TextPainter(
      text: TextSpan(
        text: '1',
        style: yearFirstDayTextStyle.copyWith(
          fontSize: marks.fontSize,
          color: yearFirstDayInk(style.color, brightness),
        ),
      ),
      textDirection: TextDirection.ltr,
    )..layout(maxWidth: number.width);
    canvas.save();
    canvas.clipRect(number);
    painter.paint(
      canvas,
      Offset(
        number.center.dx - painter.width / 2,
        number.center.dy - painter.height / 2,
      ),
    );
    canvas.restore();
    painter.dispose();
  }
  canvas.restore();
}
