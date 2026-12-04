import 'package:material_ui/material_ui.dart';

/// Provisional. The 24fps home recording shows the Done control changing, but
/// the burst itself is not a measured frame count.
const Duration doneBurstDuration = Duration(milliseconds: 420);

/// Provisional. The original entry ripple is not present in the sampled frames.
/// Long enough to still be on screen after the first database frame.
const Duration doneEnterDuration = Duration(milliseconds: 1100);

/// Provisional. The card is in the completed section by the next sampled
/// second. 600ms is intentionally a little slower than the previous 460ms
/// so the move can be followed. It is not a recovered source value.
const Duration cardMoveDuration = Duration(milliseconds: 600);

/// Wait until the route is on screen before the entry ripple. Provisional.
const Duration doneEnterDelay = Duration(milliseconds: 360);

/// Idle disc behind "Done!" on the 1220px-wide home capture: about 61px,
/// center within 2px of the word. 22 logical pixels assumes a pixel ratio
/// near 2.8 and is not a source constant.
const double doneIdleCircleSize = 22;

/// Provisional completed disc. The recording does not isolate its diameter.
const double doneCompleteCircleSize = 42;

/// Provisional entry ripple. Larger than the first attempt, which stayed
/// too close to the pale disc to see. Not measured from the original.
const double doneEnterScale = 4.6;

/// Provisional dialog open/close. The recording only shows the dialog present.
const Duration dialogDuration = Duration(milliseconds: 180);

/// Provisional. The original calendar ring draw time was not recovered.
/// 420ms with easeOutCubic is a calm middle of the suggested range.
const Duration dayRingDuration = Duration(milliseconds: 420);

/// Light base track under the ring. Provisional.
const double dayRingTrackAlpha = 0.14;

/// Ring line width as a fraction of the cell size. Provisional.
const double dayRingStrokeRatio = 0.075;

/// Provisional page transition. The original route curve was not recovered.
const Duration routeDuration = Duration(milliseconds: 280);

const Curve motionCurve = Curves.easeOutCubic;

/// Approximate tint of the idle disc. Sampled fill was about #D8B8A8 over
/// the brown habit, which is close to 46% of the habit color on white.
const double doneIdleStrength = 0.46;
