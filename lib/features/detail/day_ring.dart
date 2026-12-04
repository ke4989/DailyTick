import 'package:habitdone/domain/day_ring.dart';
import 'package:habitdone/theme/motion.dart';
import 'package:habitdone/theme/app_theme.dart';
import 'package:material_ui/material_ui.dart';

Color monthRingColor({
  required bool outside,
  required int count,
  required Color habit,
  required Brightness brightness,
}) {
  if (outside && count > 0) {
    return brightness == Brightness.dark
        ? AppColors.dark.muted
        : AppColors.light.muted;
  }
  return habit;
}

/// Draws the day ring only. The caller stacks the date number and badge on top.
///
/// The arc starts at the top and sweeps counter-clockwise. It grows from its
/// current value when the count changes, so 1/3 to 2/3 extends the arc.
class DayRingBackdrop extends StatelessWidget {
  const DayRingBackdrop({
    required this.count,
    required this.target,
    required this.color,
    required this.today,
    this.todayColor,
    super.key,
  });

  final int count;
  final int target;
  final Color color;
  final bool today;
  final Color? todayColor;

  @override
  Widget build(BuildContext context) {
    final progress = dayRingProgress(count, target);
    return TweenAnimationBuilder<double>(
      tween: Tween<double>(end: progress),
      duration: dayRingDuration,
      curve: motionCurve,
      builder: (context, value, _) {
        return CustomPaint(
          painter: DayRingPainter(
            progress: value,
            color: color,
            today: today,
            todayColor: todayColor,
          ),
        );
      },
    );
  }
}

class DayRingPainter extends CustomPainter {
  DayRingPainter({
    required this.progress,
    required this.color,
    required this.today,
    Color? todayColor,
  }) : todayColor = todayColor ?? color;

  final double progress;
  final Color color;
  final bool today;
  final Color todayColor;

  @override
  void paint(Canvas canvas, Size size) {
    final stroke = (size.shortestSide * dayRingStrokeRatio).clamp(1.8, 3.4);
    final radius = (size.shortestSide - stroke) / 2;
    final center = Offset(size.width / 2, size.height / 2);
    final rect = Rect.fromCircle(center: center, radius: radius);

    if (today) {
      canvas.drawCircle(
        center,
        radius - stroke / 2,
        Paint()..color = todayColor.withValues(alpha: 0.16),
      );
    }
    if (progress <= 0) {
      return;
    }
    canvas.drawCircle(
      center,
      radius,
      Paint()
        ..style = PaintingStyle.stroke
        ..strokeWidth = stroke
        ..color = color.withValues(alpha: dayRingTrackAlpha),
    );
    canvas.drawArc(
      rect,
      dayRingStartAngle(),
      dayRingSweepAngle(1, 1) * progress,
      false,
      Paint()
        ..style = PaintingStyle.stroke
        ..strokeWidth = stroke
        ..strokeCap = StrokeCap.round
        ..color = color,
    );
  }

  @override
  bool shouldRepaint(covariant DayRingPainter old) {
    return old.progress != progress ||
        old.color != color ||
        old.today != today ||
        old.todayColor != todayColor;
  }
}
