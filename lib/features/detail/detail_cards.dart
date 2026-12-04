import 'package:flutter_svg/flutter_svg.dart';
import 'package:habitdone/domain/habit_report.dart';
import 'package:habitdone/domain/habit_stats.dart';
import 'package:habitdone/domain/heatmap_color.dart';
import 'package:habitdone/theme/app_theme.dart';
import 'package:material_ui/material_ui.dart';

const double detailCardRadius = 24;

/// Shared shell: white card, one radius, one lift shadow, drag handle.
class DetailCard extends StatelessWidget {
  const DetailCard({
    required this.child,
    required this.index,
    this.title,
    this.trailing,
    super.key,
  });

  final Widget child;
  final int index;
  final Widget? title;
  final Widget? trailing;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 12),
      child: DecoratedBox(
        decoration: BoxDecoration(
          color: AppColors.of(context).card,
          borderRadius: BorderRadius.circular(detailCardRadius),
          boxShadow: const [
            BoxShadow(color: Color(0x0D000000), blurRadius: 14, offset: Offset(0, 6)),
          ],
        ),
        child: ClipRRect(
          borderRadius: BorderRadius.circular(detailCardRadius),
          child: Padding(
            padding: const EdgeInsets.fromLTRB(16, 12, 8, 14),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  children: [
                    if (title != null) Expanded(child: title!),
                    if (title == null) const Spacer(),
                    ?trailing,
                    ReorderableDelayedDragStartListener(
                      index: index,
                      child: const Padding(
                        padding: EdgeInsets.all(8),
                        child: Icon(Icons.drag_handle, color: Color(0xFFB8B8BD), size: 20),
                      ),
                    ),
                  ],
                ),
                Padding(
                  padding: const EdgeInsets.only(right: 8),
                  child: child,
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

/// Matches [DetailCard] during a drag: same radius, no square background.
Widget liftProxy(Widget child, int index, Animation<double> animation) {
  return AnimatedBuilder(
    animation: animation,
    builder: (context, _) {
      final lift = Curves.easeOut.transform(animation.value.clamp(0, 1));
      return Transform.scale(
        scale: 1 + 0.012 * lift,
        child: DecoratedBox(
          decoration: BoxDecoration(
            borderRadius: BorderRadius.circular(detailCardRadius),
            boxShadow: [
              BoxShadow(
                color: Color.lerp(Colors.transparent, const Color(0x24000000), lift)!,
                blurRadius: 20 * lift,
                offset: Offset(0, 8 * lift),
              ),
            ],
          ),
          child: ClipRRect(
            borderRadius: BorderRadius.circular(detailCardRadius),
            child: child,
          ),
        ),
      );
    },
  );
}

class DetailHeader extends StatelessWidget {
  const DetailHeader({
    required this.name,
    this.description,
    required this.emoji,
    required this.color,
    required this.total,
    required this.chips,
    super.key,
  });

  final String name;
  final String? description;
  final String emoji;
  final Color color;
  final int total;
  final List<String> chips;

  @override
  Widget build(BuildContext context) {
    return SizedBox(
      width: double.infinity,
      child: ClipRRect(
        borderRadius: const BorderRadius.vertical(bottom: Radius.circular(28)),
        child: ColoredBox(
          color: color,
        child: Stack(
          children: [
            Positioned.fill(
              child: CustomPaint(painter: _PatternPainter(color: color)),
            ),
            Padding(
              padding: const EdgeInsets.fromLTRB(20, 28, 20, 26),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.center,
                children: [
                  Container(
                    width: 84,
                    height: 84,
                    alignment: Alignment.center,
                    decoration: BoxDecoration(
                      color: Colors.white.withValues(alpha: 0.22),
                      borderRadius: BorderRadius.circular(26),
                    ),
                    child: Text(emoji, style: const TextStyle(fontSize: 40)),
                  ),
                  const SizedBox(height: 14),
                  Text(
                    name,
                    textAlign: TextAlign.center,
                    style: const TextStyle(
                      fontSize: 26,
                      fontWeight: FontWeight.w700,
                      color: Colors.white,
                    ),
                  ),
                  if ((description ?? '').isNotEmpty) ...[
                    const SizedBox(height: 8),
                    Text(
                      description!,
                      textAlign: TextAlign.center,
                      style: TextStyle(
                        fontSize: 14, height: 1.4, color: Colors.white.withValues(alpha: 0.9),
                      ),
                    ),
                  ],
                  const SizedBox(height: 16),
                  Wrap(
                    alignment: WrapAlignment.center,
                    spacing: 8,
                    runSpacing: 8,
                    children: [
                      for (final chip in chips)
                        Container(
                          padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 7),
                          decoration: BoxDecoration(
                            color: Colors.white.withValues(alpha: 0.18),
                            borderRadius: BorderRadius.circular(14),
                          ),
                          child: Text(
                            chip,
                            style: const TextStyle(fontSize: 12.5, color: Colors.white),
                          ),
                        ),
                    ],
                  ),
                  const SizedBox(height: 18),
                  SizedBox(
                    width: double.infinity,
                    height: 132,
                    child: Stack(
                      alignment: Alignment.center,
                      children: [
                        SvgPicture.asset(
                          'assets/illustrations/completion_laurel.svg',
                          height: 132,
                          fit: BoxFit.contain,
                          alignment: Alignment.center,
                          colorFilter: const ColorFilter.mode(Colors.white, BlendMode.srcIn),
                        ),
                        Column(
                          mainAxisSize: MainAxisSize.min,
                          children: [
                            Text(
                              '总计',
                              style: TextStyle(
                                fontSize: 12,
                                color: Colors.white.withValues(alpha: 0.85),
                              ),
                            ),
                            SizedBox(
                              width: 96,
                              child: FittedBox(
                                fit: BoxFit.scaleDown,
                                child: Text(
                                  '$total',
                                  style: const TextStyle(
                                    fontSize: 46,
                                    height: 1.05,
                                    fontWeight: FontWeight.w600,
                                    color: Colors.white,
                                  ),
                                ),
                              ),
                            ),
                            Text(
                              '完成',
                              style: TextStyle(
                                fontSize: 12,
                                color: Colors.white.withValues(alpha: 0.85),
                              ),
                            ),
                          ],
                        ),
                      ],
                    ),
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
      ),
    );
  }
}

class _PatternPainter extends CustomPainter {
  _PatternPainter({required this.color});

  final Color color;

  @override
  void paint(Canvas canvas, Size size) {
    final paint = Paint()
      ..style = PaintingStyle.stroke
      ..strokeWidth = 2
      ..color = Colors.white.withValues(alpha: 0.09);
    const step = 62.0;
    for (var y = 12.0; y < size.height; y += step) {
      for (var x = 12.0; x < size.width; x += step) {
        final offset = Offset(x + ((y ~/ step).isEven ? 0 : step / 2), y);
        canvas.drawRRect(
          RRect.fromRectAndRadius(
            Rect.fromCenter(center: offset, width: 22, height: 22),
            const Radius.circular(6),
          ),
          paint,
        );
        canvas.drawCircle(offset + const Offset(12, 12), 3, paint);
      }
    }
  }

  @override
  bool shouldRepaint(covariant _PatternPainter old) => old.color != color;
}

class MilestoneCard extends StatelessWidget {
  const MilestoneCard({
    required this.current,
    required this.best,
    required this.color,
    required this.index,
    super.key,
  });

  final StreakSpan current;
  final StreakSpan best;
  final Color color;
  final int index;

  @override
  Widget build(BuildContext context) {
    return DetailCard(
      index: index,
      title: const Text('里程碑', style: TextStyle(fontSize: 17, fontWeight: FontWeight.w700)),
      child: Row(
        children: [
          _StreakBlock(
            color: color,
            value: '${current.days}',
            label: '当前连续',
            caption: formatStreakSpan(current),
          ),
          _StreakBlock(
            color: color,
            value: '${best.days}',
            label: '最佳连续',
            caption: formatStreakSpan(best),
          ),
        ],
      ),
    );
  }
}

String formatStreakSpan(StreakSpan span) {
  if (span.days == 0 || span.start == null || span.end == null) {
    return '—';
  }
  String text(DateTime day) => '${day.year}/${day.month}/${day.day}';
  return '${text(span.start!)} ~ ${text(span.end!)}';
}

class _StreakBlock extends StatelessWidget {
  const _StreakBlock({
    required this.color,
    required this.value,
    required this.label,
    required this.caption,
  });

  final Color color;
  final String value;
  final String label;
  final String caption;

  @override
  Widget build(BuildContext context) {
    return Expanded(
      child: Column(
        children: [
          Text.rich(
            TextSpan(
              children: [
                TextSpan(
                  text: value,
                  style: TextStyle(fontSize: 30, fontWeight: FontWeight.w700, color: color),
                ),
                const TextSpan(text: ' 天', style: TextStyle(fontSize: 13)),
              ],
            ),
          ),
          const SizedBox(height: 2),
          Text(label, style: const TextStyle(fontSize: 12, color: Color(0xFF8E8E93))),
          if (caption.isNotEmpty) ...[
            const SizedBox(height: 2),
            Text(
              caption,
              style: const TextStyle(fontSize: 10, color: Color(0xFFB8B8BD)),
            ),
          ],
        ],
      ),
    );
  }
}

class PeriodCard extends StatelessWidget {
  const PeriodCard({required this.facts, required this.color, required this.index, super.key});

  final PeriodFacts facts;
  final Color color;
  final int index;

  @override
  Widget build(BuildContext context) {
    final end = facts.end;
    final ratio = facts.spanDays == null || facts.spanDays == 0
        ? 0.0
        : (facts.elapsedDays / facts.spanDays!).clamp(0.0, 1.0);
    return DetailCard(
      index: index,
      title: const Text('习惯期限', style: TextStyle(fontSize: 17, fontWeight: FontWeight.w700)),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Expanded(
                child: Text(
                  end == null ? '${_date(facts.start)} ~ 无截止' : '${_date(facts.start)} ~ ${_date(end)}',
                  style: const TextStyle(fontSize: 13, color: Color(0xFF8E8E93)),
                ),
              ),
              Text('已持续 ${facts.elapsedDays} 天', style: const TextStyle(fontSize: 13)),
            ],
          ),
          const SizedBox(height: 12),
          ClipRRect(
            borderRadius: BorderRadius.circular(10),
            child: Stack(
              children: [
                Container(height: 24, color: const Color(0xFFF2F2F4)),
                FractionallySizedBox(
                  widthFactor: ratio == 0 ? 0.02 : ratio,
                  child: Container(
                    height: 24,
                    decoration: BoxDecoration(
                      gradient: LinearGradient(
                        colors: [habitTint(color, 0.35), color],
                      ),
                    ),
                  ),
                ),
              ],
            ),
          ),
          const SizedBox(height: 6),
          Row(
            children: [
              Text(_date(facts.start), style: const TextStyle(fontSize: 10, color: Color(0xFF8E8E93))),
              const Spacer(),
              Text(
                end == null ? '长期' : _date(end),
                style: const TextStyle(fontSize: 10, color: Color(0xFF8E8E93)),
              ),
            ],
          ),
        ],
      ),
    );
  }
}

class WeekCard extends StatelessWidget {
  const WeekCard({
    required this.stats,
    required this.counts,
    required this.target,
    required this.week,
    required this.weekStart,
    required this.color,
    required this.index,
    required this.notes,
    required this.onPrevious,
    required this.onNext,
    this.goalLine,
    super.key,
  });

  final SpanStats stats;
  final List<int?> counts;
  final int target;
  final DateTime week;
  final int weekStart;
  final Color color;
  final int index;
  final int notes;
  final String? goalLine;
  final VoidCallback onPrevious;
  final VoidCallback? onNext;

  @override
  Widget build(BuildContext context) {
    final peak = counts.fold<int>(0, (max, value) => (value ?? 0) > max ? value! : max);
    final scale = peak == 0 ? 1 : peak;
    return DetailCard(
      index: index,
      title: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text('第 ${_weekNumber(week)} 周', style: const TextStyle(fontSize: 17, fontWeight: FontWeight.w700)),
          const SizedBox(height: 2),
          Text(
            '${week.month}.${week.day} - ${week.add(const Duration(days: 6)).month}.${week.add(const Duration(days: 6)).day}',
            style: const TextStyle(fontSize: 12, color: Color(0xFF8E8E93)),
          ),
        ],
      ),
      trailing: Row(
        children: [
          _NavButton(icon: Icons.chevron_left, onTap: onPrevious),
          const SizedBox(width: 6),
          _NavButton(icon: Icons.chevron_right, onTap: onNext),
        ],
      ),
      child: Column(
        children: [
          const SizedBox(height: 8),
          SizedBox(
            height: 74,
            child: Row(
              children: [
                for (var i = 0; i < 7; i++)
                  Expanded(
                    child: Column(
                      children: [
                        Expanded(
                          child: Align(
                            alignment: Alignment.bottomCenter,
                            child: Container(
                              width: 13,
                              height: 12 + 44 * (((counts[i] ?? 0) / scale).clamp(0, 1)),
                              decoration: BoxDecoration(
                                color: (counts[i] ?? 0) == 0
                                    ? const Color(0xFFF2F2F4)
                                    : habitTint(color, heatmapFillStrength(counts[i]!, target)),
                                borderRadius: BorderRadius.circular(7),
                              ),
                            ),
                          ),
                        ),
                        const SizedBox(height: 6),
                        Text(
                          _weekday(weekStart, i),
                          style: const TextStyle(fontSize: 11, color: Color(0xFF8E8E93)),
                        ),
                      ],
                    ),
                  ),
              ],
            ),
          ),
          const Divider(height: 20, color: Color(0xFFF0F0F2)),
          if (goalLine != null)
            Padding(
              padding: const EdgeInsets.only(bottom: 8),
              child: Text(goalLine!, style: const TextStyle(fontSize: 13, color: Color(0xFF8E8E93))),
            ),
          MetricRow(
            metrics: [
              ('完成天数', '${stats.metDays}'),
              ('打卡次数', '${stats.checkTotal}'),
              ('周完成率', _rate(stats)),
              ('小记数', '$notes'),
            ],
          ),
        ],
      ),
    );
  }
}

class MonthCard extends StatelessWidget {
  const MonthCard({
    required this.month,
    required this.stats,
    required this.color,
    required this.index,
    required this.notes,
    required this.calendar,
    required this.onPrevious,
    required this.onNext,
    this.goalLine,
    super.key,
  });

  final DateTime month;
  final SpanStats stats;
  final Color color;
  final int index;
  final int notes;
  final String? goalLine;
  final Widget calendar;
  final VoidCallback onPrevious;
  final VoidCallback? onNext;

  @override
  Widget build(BuildContext context) {
    return DetailCard(
      index: index,
      title: Row(
        children: [
          Text(
            '${month.year}年${month.month}月',
            style: const TextStyle(fontSize: 17, fontWeight: FontWeight.w700),
          ),
        ],
      ),
      trailing: Row(
        children: [
          _NavButton(icon: Icons.chevron_left, onTap: onPrevious),
          const SizedBox(width: 6),
          _NavButton(icon: Icons.chevron_right, onTap: onNext),
        ],
      ),
      child: Column(
        children: [
          calendar,
          const Divider(height: 20, color: Color(0xFFF0F0F2)),
          if (goalLine != null)
            Padding(
              padding: const EdgeInsets.only(bottom: 8),
              child: Text(goalLine!, style: const TextStyle(fontSize: 13, color: Color(0xFF8E8E93))),
            ),
          MetricRow(
            metrics: [
              ('完成天数', '${stats.metDays}'),
              ('打卡次数', '${stats.checkTotal}'),
              ('月完成率', _rate(stats)),
              ('小记数', '$notes'),
            ],
          ),
        ],
      ),
    );
  }
}

class YearCard extends StatelessWidget {
  const YearCard({
    required this.year,
    required this.stats,
    required this.notes,
    required this.color,
    required this.index,
    required this.heatmap,
    required this.onPrevious,
    required this.onNext,
    super.key,
  });

  final int year;
  final SpanStats stats;
  final int notes;
  final Color color;
  final int index;
  final Widget heatmap;
  final VoidCallback? onPrevious;
  final VoidCallback? onNext;

  @override
  Widget build(BuildContext context) {
    return DetailCard(
      index: index,
      title: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text('$year', style: const TextStyle(fontSize: 17, fontWeight: FontWeight.w700)),
          const SizedBox(height: 2),
          const Text(
            '年度完成热力图',
            style: TextStyle(fontSize: 12, color: Color(0xFF8E8E93)),
          ),
        ],
      ),
      trailing: Row(
        children: [
          _NavButton(icon: Icons.chevron_left, onTap: onPrevious),
          const SizedBox(width: 6),
          _NavButton(icon: Icons.chevron_right, onTap: onNext),
        ],
      ),
      child: Column(
        children: [
          const SizedBox(height: 8),
          heatmap,
          const Divider(height: 20, color: Color(0xFFF0F0F2)),
          MetricRow(
            metrics: [
              ('完成天数', '${stats.metDays}'),
              ('打卡次数', '${stats.checkTotal}'),
              ('年完成率', _rate(stats)),
              ('小记数', '$notes'),
            ],
          ),
        ],
      ),
    );
  }
}

class MetricRow extends StatelessWidget {
  const MetricRow({required this.metrics, super.key});

  final List<(String, String)> metrics;

  @override
  Widget build(BuildContext context) {
    return Row(
      children: [
        for (final metric in metrics)
          Expanded(
            child: Column(
              children: [
                Text(
                  metric.$1,
                  style: const TextStyle(fontSize: 11, color: Color(0xFF8E8E93)),
                ),
                const SizedBox(height: 4),
                Text(
                  metric.$2,
                  style: const TextStyle(fontSize: 22, fontWeight: FontWeight.w600),
                ),
              ],
            ),
          ),
      ],
    );
  }
}

class _NavButton extends StatelessWidget {
  const _NavButton({required this.icon, required this.onTap});

  final IconData icon;
  final VoidCallback? onTap;

  @override
  Widget build(BuildContext context) {
    return Material(
      color: AppColors.of(context).chipFill,
      borderRadius: BorderRadius.circular(12),
      child: InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(12),
        child: SizedBox(
          width: 34,
          height: 34,
          child: Icon(
            icon,
            size: 18,
            color: onTap == null ? AppColors.of(context).muted : AppColors.of(context).ink,
          ),
        ),
      ),
    );
  }
}

String _date(DateTime day) => '${day.year}/${day.month}/${day.day}';

String _rate(SpanStats stats) {
  if (stats.eligibleDays == 0) {
    return '—';
  }
  return '${(stats.rate * 100).toStringAsFixed(1)}%';
}

String _weekday(int weekStart, int row) {
  const names = ['一', '二', '三', '四', '五', '六', '日'];
  return names[(weekStart - 1 + row) % 7];
}

int _weekNumber(DateTime week) {
  final first = DateTime(week.year, 1, 1);
  return ((week.difference(first).inDays + first.weekday) / 7).ceil();
}
