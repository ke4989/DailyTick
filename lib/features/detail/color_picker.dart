import 'package:habitdone/theme/app_theme.dart';
import 'package:material_ui/material_ui.dart';

/// Presets keep the two colors sampled from the original app first.
const List<int> habitPresetColors = [
  0xA76F54,
  0xCA6182,
  0x5B7C99,
  0x6E8B74,
  0xC87F4A,
];

const List<int> appAccentPresets = [
  0x323232,
  0xA76F54,
  0xCA6182,
  0x5B7C99,
  0x6E8B74,
];

class ThemeColorField extends StatelessWidget {
  const ThemeColorField({
    required this.value,
    required this.onChanged,
    this.presets = habitPresetColors,
    super.key,
  });

  final int value;
  final ValueChanged<int> onChanged;
  final List<int> presets;

  @override
  Widget build(BuildContext context) {
    final custom = !presets.contains(value);
    return SizedBox(
      height: 44,
      child: ListView.separated(
        scrollDirection: Axis.horizontal,
        itemCount: presets.length + 1,
        separatorBuilder: (context, index) => const SizedBox(width: 10),
        itemBuilder: (context, index) {
          if (index == presets.length) {
            return _CustomSwatch(value: value, selected: custom, onChanged: onChanged);
          }
          final preset = presets[index];
          return _Swatch(
            color: habitColor(preset),
            selected: preset == value,
            onTap: () => onChanged(preset),
          );
        },
      ),
    );
  }
}

class _Swatch extends StatelessWidget {
  const _Swatch({required this.color, required this.selected, required this.onTap});

  final Color color;
  final bool selected;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final ink = color.computeLuminance() > 0.62 ? const Color(0xFF323232) : Colors.white;
    return GestureDetector(
      onTap: onTap,
      child: Container(
        width: 40,
        height: 40,
        decoration: BoxDecoration(
          color: color,
          shape: BoxShape.circle,
          border: Border.all(color: selected ? AppColors.of(context).ink : Colors.white, width: selected ? 2.5 : 2),
          boxShadow: [
            BoxShadow(
              color: selected ? color.withValues(alpha: 0.55) : Colors.transparent,
              blurRadius: selected ? 10 : 0,
              spreadRadius: selected ? 1 : 0,
            ),
          ],
        ),
        child: selected ? Icon(Icons.check, color: ink, size: 20) : null,
      ),
    );
  }
}

class _CustomSwatch extends StatelessWidget {
  const _CustomSwatch({required this.value, required this.selected, required this.onChanged});

  final int value;
  final bool selected;
  final ValueChanged<int> onChanged;

  @override
  Widget build(BuildContext context) {
    return GestureDetector(
      onTap: () async {
        final picked = await showModalBottomSheet<int>(
          context: context,
          isScrollControlled: true,
          backgroundColor: AppColors.of(context).card,
          builder: (context) => _ColorPad(initial: habitColor(value)),
        );
        if (picked != null) {
          onChanged(picked);
        }
      },
      child: Container(
        width: 40,
        height: 40,
        decoration: BoxDecoration(
          shape: BoxShape.circle,
          border: Border.all(color: selected ? AppColors.of(context).ink : Colors.white, width: selected ? 2.5 : 2),
          gradient: const SweepGradient(
            colors: [
              Color(0xFFFF5A5A),
              Color(0xFFFFFF5A),
              Color(0xFF5AFF7A),
              Color(0xFF5AD8FF),
              Color(0xFF6A5AFF),
              Color(0xFFFF5AD8),
              Color(0xFFFF5A5A),
            ],
          ),
        ),
        child: Icon(selected ? Icons.check : Icons.colorize, size: 18, color: Colors.white),
      ),
    );
  }
}

class _ColorPad extends StatefulWidget {
  const _ColorPad({required this.initial});

  final Color initial;

  @override
  State<_ColorPad> createState() => _ColorPadState();
}

class _ColorPadState extends State<_ColorPad> {
  late HSVColor _hsv = HSVColor.fromColor(widget.initial);

  @override
  Widget build(BuildContext context) {
    final colors = AppColors.of(context);
    return SafeArea(
      child: Padding(
        padding: const EdgeInsets.fromLTRB(20, 16, 20, 16),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Row(
              children: [
                Container(
                  width: 36,
                  height: 36,
                  decoration: BoxDecoration(color: _hsv.toColor(), shape: BoxShape.circle),
                ),
                const SizedBox(width: 12),
                Text('自定义颜色', style: TextStyle(fontSize: 17, fontWeight: FontWeight.w700, color: colors.ink)),
              ],
            ),
            const SizedBox(height: 16),
            SizedBox(
              height: 180,
              child: LayoutBuilder(
                builder: (context, constraints) {
                  void place(Offset local) {
                    final saturation = (local.dx / constraints.maxWidth).clamp(0.0, 1.0);
                    final value = (1 - local.dy / constraints.maxHeight).clamp(0.0, 1.0);
                    setState(() => _hsv = _hsv.withSaturation(saturation).withValue(value));
                  }

                  return GestureDetector(
                    onPanDown: (details) => place(details.localPosition),
                    onPanUpdate: (details) => place(details.localPosition),
                    child: CustomPaint(
                      painter: _SvPainter(_hsv),
                      child: const SizedBox.expand(),
                    ),
                  );
                },
              ),
            ),
            const SizedBox(height: 18),
            _HueBar(
              hue: _hsv.hue,
              onChanged: (hue) => setState(() => _hsv = _hsv.withHue(hue)),
            ),
            const SizedBox(height: 18),
            Row(
              children: [
                Expanded(
                  child: OutlinedButton(
                    onPressed: () => Navigator.pop(context),
                    child: const Text('取消'),
                  ),
                ),
                const SizedBox(width: 12),
                Expanded(
                  child: FilledButton(
                    onPressed: () => Navigator.pop(context, _hsv.toColor().toARGB32() & 0xFFFFFF),
                    child: const Text('使用'),
                  ),
                ),
              ],
            ),
          ],
        ),
      ),
    );
  }
}

class _HueBar extends StatelessWidget {
  const _HueBar({required this.hue, required this.onChanged});

  final double hue;
  final ValueChanged<double> onChanged;

  @override
  Widget build(BuildContext context) {
    return SliderTheme(
      data: SliderTheme.of(context).copyWith(
        trackHeight: 16,
        thumbShape: const RoundSliderThumbShape(enabledThumbRadius: 10),
        overlayShape: const RoundSliderOverlayShape(overlayRadius: 16),
        activeTrackColor: Colors.transparent,
        inactiveTrackColor: Colors.transparent,
        thumbColor: Colors.white,
      ),
      child: Stack(
        alignment: Alignment.center,
        children: [
          Container(
            height: 16,
            decoration: BoxDecoration(
              borderRadius: BorderRadius.circular(8),
              gradient: const LinearGradient(
                colors: [
                  Color(0xFFFF5A5A),
                  Color(0xFFFFFF5A),
                  Color(0xFF5AFF7A),
                  Color(0xFF5AD8FF),
                  Color(0xFF6A5AFF),
                  Color(0xFFFF5AD8),
                  Color(0xFFFF5A5A),
                ],
              ),
            ),
          ),
          Slider(value: hue, max: 360, onChanged: onChanged),
        ],
      ),
    );
  }
}

class _SvPainter extends CustomPainter {
  const _SvPainter(this.hsv);

  final HSVColor hsv;

  @override
  void paint(Canvas canvas, Size size) {
    final rect = Offset.zero & size;
    final hue = HSVColor.fromAHSV(1, hsv.hue, 1, 1).toColor();
    canvas.drawRect(
      rect,
      Paint()
        ..shader = LinearGradient(colors: [Colors.white, hue]).createShader(rect),
    );
    canvas.drawRect(
      rect,
      Paint()
        ..shader = const LinearGradient(
          begin: Alignment.topCenter,
          end: Alignment.bottomCenter,
          colors: [Colors.transparent, Colors.black],
        ).createShader(rect),
    );
    final center = Offset(hsv.saturation * size.width, (1 - hsv.value) * size.height);
    canvas.drawCircle(center, 8, Paint()..color = Colors.white);
    canvas.drawCircle(center, 6, Paint()..color = hsv.toColor());
  }

  @override
  bool shouldRepaint(covariant _SvPainter oldDelegate) => oldDelegate.hsv != hsv;
}
