import 'dart:math' as math;

/// Ring fill for one day: min(count / target, 1).
/// A target of 1 fills on the first check and extra counts change nothing.
double dayRingProgress(int count, int target) {
  if (target <= 0 || count <= 0) {
    return 0;
  }
  return (count / target).clamp(0.0, 1.0);
}

/// Starts at the top of the cell and runs counter-clockwise.
///
/// Flutter arcs start at 3 o'clock with positive angles going clockwise, so
/// the top is -pi/2 and a counter-clockwise sweep is negative.
double dayRingStartAngle() => -math.pi / 2;

double dayRingSweepAngle(int count, int target) {
  return -2 * math.pi * dayRingProgress(count, target);
}

/// Corner number for a day cell. Null means the corner stays empty.
/// The value is the stored count, not the amount above the target.
int? checkNumberBadge(int count, {required bool visible}) {
  if (!visible || count <= 0) {
    return null;
  }
  return count;
}
