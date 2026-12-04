import 'package:habitdone/theme/app_theme.dart';
import 'package:habitdone/theme/motion.dart';
import 'package:material_ui/material_ui.dart';

enum DoneBurst { none, complete, reverse }

class DoneButton extends StatefulWidget {
  const DoneButton({
    required this.done,
    required this.color,
    required this.count,
    required this.target,
    required this.onPressed,
    this.playEntrance = false,
    this.onEntranceStarted,
    super.key,
  });

  final bool done;
  final Color color;
  final int count;
  final int target;
  final VoidCallback onPressed;
  final bool playEntrance;
  final VoidCallback? onEntranceStarted;

  @override
  DoneButtonState createState() => DoneButtonState();
}

class DoneButtonState extends State<DoneButton> with TickerProviderStateMixin {
  late final AnimationController _burst = AnimationController(
    vsync: this,
    duration: doneBurstDuration,
  );
  late final AnimationController _enter = AnimationController(
    vsync: this,
    duration: doneEnterDuration,
  );
  late final AnimationController _pulse = AnimationController(
    vsync: this,
    duration: const Duration(milliseconds: 180),
  );
  bool _playing = false;

  @override
  void initState() {
    super.initState();
    _burst.value = widget.done ? 1 : 0;
    if (widget.playEntrance && !widget.done) {
      WidgetsBinding.instance.addPostFrameCallback((_) async {
        await Future<void>.delayed(doneEnterDelay);
        if (!mounted || widget.done || _playing || _enter.isAnimating) {
          return;
        }
        widget.onEntranceStarted?.call();
        await _enter.forward(from: 0);
      });
    } else {
      _enter.value = 1;
    }
  }

  @override
  void didUpdateWidget(DoneButton oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (_playing) {
      return;
    }
    if (widget.done != oldWidget.done) {
      _burst.value = widget.done ? 1 : 0;
    }
  }

  Future<void> playComplete() async {
    _playing = true;
    _enter.value = 1;
    try {
      await _burst.forward(from: 0);
    } finally {
      _playing = false;
    }
  }

  Future<void> playReverse() async {
    _playing = true;
    _enter.value = 1;
    try {
      await _burst.reverse(from: 1);
    } finally {
      _playing = false;
    }
  }

  Future<void> pulse() async {
    if (_playing) {
      return;
    }
    await _pulse.forward(from: 0);
    if (mounted) {
      await _pulse.reverse();
    }
  }

  void snapToDone(bool done) {
    _burst.stop();
    _playing = false;
    _burst.value = done ? 1 : 0;
  }

  @override
  void dispose() {
    _burst.dispose();
    _enter.dispose();
    _pulse.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final idle = Color.alphaBlend(
      widget.color.withValues(alpha: doneIdleStrength),
      Colors.white,
    );
    return GestureDetector(
      behavior: HitTestBehavior.opaque,
      onTap: widget.onPressed,
      child: SizedBox(
        width: 72,
        height: 42,
        child: AnimatedBuilder(
          animation: Listenable.merge([_burst, _enter, _pulse]),
          builder: (context, _) {
            final t = motionCurve.transform(_burst.value);
            final enter = motionCurve.transform(_enter.value);
            final circleSize =
                doneIdleCircleSize + (doneCompleteCircleSize - doneIdleCircleSize) * t;
            final ripple = doneIdleCircleSize * (1 + (doneEnterScale - 1) * enter);
            final scale = 1 + _pulse.value * 0.08;
            return Transform.scale(
              scale: scale,
              child: Stack(
                alignment: Alignment.center,
                clipBehavior: Clip.none,
                children: [
                  if (enter < 1) ...[
                    Opacity(
                      opacity: (1 - enter) * 0.28,
                      child: Container(
                        width: ripple,
                        height: ripple,
                        decoration: BoxDecoration(shape: BoxShape.circle, color: widget.color),
                      ),
                    ),
                    Container(
                      width: ripple,
                      height: ripple,
                      decoration: BoxDecoration(
                        shape: BoxShape.circle,
                        border: Border.all(
                          color: widget.color.withValues(alpha: (1 - enter) * 0.85),
                          width: 2.5,
                        ),
                      ),
                    ),
                  ],
                  Container(
                    width: circleSize,
                    height: circleSize,
                    decoration: BoxDecoration(
                      shape: BoxShape.circle,
                      color: Color.lerp(idle, widget.color, t),
                    ),
                  ),
                  Opacity(
                    opacity: (1 - t).clamp(0, 1),
                    child: Column(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        const Text(
                          'Done!',
                          style: TextStyle(
                            fontSize: 15,
                            fontWeight: FontWeight.w600,
                            color: labelInk,
                          ),
                        ),
                        if (widget.target > 1)
                          Text(
                            '${widget.count}/${widget.target}',
                            style: const TextStyle(fontSize: 10, color: labelInk),
                          ),
                      ],
                    ),
                  ),
                  Opacity(
                    opacity: ((t - 0.4) / 0.6).clamp(0, 1),
                    child: const Icon(Icons.check, color: Colors.white, size: 20),
                  ),
                ],
              ),
            );
          },
        ),
      ),
    );
  }
}
