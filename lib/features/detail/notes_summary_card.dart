import 'package:habitdone/domain/note_counts.dart';
import 'package:habitdone/features/detail/detail_cards.dart';
import 'package:habitdone/theme/app_theme.dart';
import 'package:material_ui/material_ui.dart';

class NotesSummaryCard extends StatelessWidget {
  const NotesSummaryCard({
    required this.counts,
    required this.color,
    required this.index,
    required this.onOpen,
    super.key,
  });

  final NoteCounts counts;
  final Color color;
  final int index;
  final VoidCallback onOpen;

  @override
  Widget build(BuildContext context) => buildForColors(AppColors.of(context));

  /// Palette-based composition also allows callback checks without rendering.
  ReorderableDelayedDragStartListener buildForColors(AppColors colors) =>
      ReorderableDelayedDragStartListener(
        index: index,
        child: DetailCard(
          index: index,
          title: const Text(
            '小记汇总',
            style: TextStyle(fontSize: 17, fontWeight: FontWeight.w700),
          ),
          child: IntrinsicHeight(
            child: ConstrainedBox(
              constraints: const BoxConstraints(minHeight: 80),
              child: Row(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  for (final metric in [
                    ('total', '累计小记', counts.total),
                    ('month', '本月小记', counts.month),
                    ('year', '本年小记', counts.year),
                  ])
                    Expanded(
                      child: Column(
                        mainAxisAlignment: MainAxisAlignment.center,
                        children: [
                          Text(
                            metric.$2,
                            style: const TextStyle(
                              fontSize: 11,
                              color: Color(0xFF8E8E93),
                            ),
                          ),
                          const SizedBox(height: 4),
                          Semantics(
                            button: true,
                            label: '${metric.$2}，打开小记汇总',
                            child: Material(
                              color: Colors.transparent,
                              child: InkWell(
                                key: ValueKey('notes-${metric.$1}'),
                                onTap: onOpen,
                                borderRadius: BorderRadius.circular(12),
                                child: ConstrainedBox(
                                  constraints: const BoxConstraints(
                                    minWidth: 48,
                                    minHeight: 48,
                                  ),
                                  child: Center(
                                    child: Text(
                                      '${metric.$3}',
                                      style: TextStyle(
                                        fontSize: 22,
                                        fontWeight: FontWeight.w600,
                                        color: color,
                                      ),
                                    ),
                                  ),
                                ),
                              ),
                            ),
                          ),
                        ],
                      ),
                    ),
                  const SizedBox(width: 8),
                  Semantics(
                    button: true,
                    label: '打开小记汇总',
                    child: Material(
                      color: colors.chipFill,
                      borderRadius: BorderRadius.circular(12),
                      clipBehavior: Clip.antiAlias,
                      child: InkWell(
                        key: const ValueKey('notes-open'),
                        onTap: onOpen,
                        child: SizedBox(
                          width: 48,
                          child: Icon(Icons.chevron_right, color: colors.ink),
                        ),
                      ),
                    ),
                  ),
                ],
              ),
            ),
          ),
        ),
      );
}
