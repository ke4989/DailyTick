import 'package:habitdone/theme/app_theme.dart';
import 'package:material_ui/material_ui.dart';

/// Kept for a later trigger check. The 2026-11-12 check-in recording does not
/// show this overlay; it shows the Done button and the completed section.
class CelebrationOverlay extends StatefulWidget {
  const CelebrationOverlay({required this.habitName, required this.onFinished, super.key});

  final String habitName;
  final VoidCallback onFinished;

  @override
  State<CelebrationOverlay> createState() => _CelebrationOverlayState();
}

class _CelebrationOverlayState extends State<CelebrationOverlay>
    with SingleTickerProviderStateMixin {
  late final AnimationController _controller = AnimationController(
    vsync: this,
    duration: const Duration(microseconds: 2433333),
  );

  @override
  void initState() {
    super.initState();
    _controller.forward().whenComplete(widget.onFinished);
  }

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return ColoredBox(
      color: labelInk.withValues(alpha: 0.28),
      child: Center(child: Text(widget.habitName)),
    );
  }
}
