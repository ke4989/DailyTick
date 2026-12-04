import 'package:habitdone/theme/motion.dart';
import 'package:material_ui/material_ui.dart';

/// Paints one card in the overlay while its list slot is invisible.
///
/// [from] and [to] are captured overlay coordinates. The flight listens to
/// [progress] itself, so the home list does not rebuild on every frame.
class FlyingCard extends StatelessWidget {
  const FlyingCard({
    required this.portal,
    required this.flying,
    required this.progress,
    required this.child,
    required this.flightChild,
    this.from,
    this.to,
    super.key,
  });

  final OverlayPortalController portal;
  final bool flying;
  final Offset? from;
  final Offset? to;
  final Animation<double> progress;
  final Widget child;
  final Widget flightChild;

  @override
  Widget build(BuildContext context) {
    return OverlayPortal.overlayChildLayoutBuilder(
      controller: portal,
      overlayChildBuilder: (context, info) {
        return AnimatedBuilder(
          animation: progress,
          child: RepaintBoundary(child: flightChild),
          builder: (context, child) {
            final origin = from;
            if (!flying || origin == null) {
              return const SizedBox.shrink();
            }
            final destination = to ?? origin;
            final t = motionCurve.transform(progress.value.clamp(0, 1));
            final pos = Offset.lerp(origin, destination, t)!;
            return Positioned(
              left: pos.dx,
              top: pos.dy,
              width: info.childSize.width,
              height: info.childSize.height,
              child: IgnorePointer(child: child),
            );
          },
        );
      },
      child: IgnorePointer(
        ignoring: flying,
        child: Opacity(opacity: flying ? 0 : 1, child: child),
      ),
    );
  }
}
