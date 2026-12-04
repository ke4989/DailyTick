import 'package:habitdone/theme/app_theme.dart';
import 'package:habitdone/theme/motion.dart';
import 'package:material_ui/material_ui.dart';

enum AppNoticeKind { success, info, warning, error }

Duration noticeDuration(AppNoticeKind kind) {
  return switch (kind) {
    AppNoticeKind.success || AppNoticeKind.info => const Duration(milliseconds: 2200),
    AppNoticeKind.warning => const Duration(milliseconds: 3200),
    AppNoticeKind.error => const Duration(milliseconds: 4200),
  };
}

OverlayEntry? _currentNotice;

void showAppNotice(
  BuildContext context,
  String message, {
  AppNoticeKind kind = AppNoticeKind.info,
}) {
  final overlay = Overlay.maybeOf(context, rootOverlay: true);
  if (overlay == null || message.trim().isEmpty) {
    return;
  }
  _currentNotice?.remove();
  late final OverlayEntry entry;
  entry = OverlayEntry(
    builder: (context) => _NoticeCard(
      message: message,
      kind: kind,
      onDone: () {
        if (_currentNotice == entry) {
          _currentNotice = null;
        }
        entry.remove();
      },
    ),
  );
  _currentNotice = entry;
  overlay.insert(entry);
}

class _NoticeCard extends StatefulWidget {
  const _NoticeCard({required this.message, required this.kind, required this.onDone});

  final String message;
  final AppNoticeKind kind;
  final VoidCallback onDone;

  @override
  State<_NoticeCard> createState() => _NoticeCardState();
}

class _NoticeCardState extends State<_NoticeCard> with SingleTickerProviderStateMixin {
  late final AnimationController _controller = AnimationController(
    vsync: this,
    duration: const Duration(milliseconds: 220),
  );

  @override
  void initState() {
    super.initState();
    _controller.forward();
    Future<void>.delayed(noticeDuration(widget.kind), _close);
  }

  Future<void> _close() async {
    if (!mounted) {
      return;
    }
    await _controller.reverse();
    if (mounted) {
      widget.onDone();
    }
  }

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final keyboard = MediaQuery.viewInsetsOf(context).bottom;
    final safe = MediaQuery.paddingOf(context).bottom;
    final bottom = keyboard > 0 ? keyboard + 16 : safe + 28;
    final curved = CurvedAnimation(parent: _controller, curve: motionCurve);
    return Positioned(
      left: 28,
      right: 28,
      bottom: bottom,
      child: IgnorePointer(
        child: FadeTransition(
          opacity: curved,
          child: SlideTransition(
            position: Tween<Offset>(begin: const Offset(0, 0.25), end: Offset.zero).animate(curved),
            child: ScaleTransition(
              scale: Tween<double>(begin: 0.98, end: 1).animate(curved),
              child: Center(
                child: Material(
                  color: AppColors.of(context).card,
                  elevation: 0,
                  borderRadius: BorderRadius.circular(18),
                  child: DecoratedBox(
                    decoration: BoxDecoration(
                      color: AppColors.of(context).card,
                      borderRadius: BorderRadius.circular(18),
                      boxShadow: const [
                        BoxShadow(color: Color(0x24000000), blurRadius: 18, offset: Offset(0, 8)),
                      ],
                    ),
                    child: Padding(
                      padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
                      child: Row(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          Icon(_icon(widget.kind), size: 18, color: _color(widget.kind)),
                          const SizedBox(width: 8),
                          Flexible(
                            child: Text(
                              widget.message,
                              style: TextStyle(fontSize: 14, height: 1.3, color: AppColors.of(context).ink),
                            ),
                          ),
                        ],
                      ),
                    ),
                  ),
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }
}

IconData _icon(AppNoticeKind kind) {
  return switch (kind) {
    AppNoticeKind.success => Icons.check_circle_outline,
    AppNoticeKind.info => Icons.info_outline,
    AppNoticeKind.warning => Icons.error_outline,
    AppNoticeKind.error => Icons.highlight_off,
  };
}

Color _color(AppNoticeKind kind) {
  return switch (kind) {
    AppNoticeKind.success => const Color(0xFF2F7D4A),
    AppNoticeKind.info => const Color(0xFF3A3A3C),
    AppNoticeKind.warning => const Color(0xFF9A5B12),
    AppNoticeKind.error => const Color(0xFFB42318),
  };
}
