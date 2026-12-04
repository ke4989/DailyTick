import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:habitdone/data/habit_repository.dart';
import 'package:habitdone/features/common/app_notice.dart';
import 'package:habitdone/features/home/home_controller.dart';
import 'package:habitdone/theme/app_theme.dart';
import 'package:material_ui/material_ui.dart';

class ArchivePage extends ConsumerWidget {
  const ArchivePage({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final habits = ref.watch(homeHabitsProvider);
    return Scaffold(
      backgroundColor: AppColors.of(context).page,
      appBar: AppBar(backgroundColor: AppColors.of(context).page, elevation: 0, title: const Text('习惯归档')),
      body: habits.when(
        data: (items) {
          final archived = items.where((item) => item.archived).toList();
          if (archived.isEmpty) {
            return const Center(child: Text('没有归档的习惯'));
          }
          return ListView(
            padding: const EdgeInsets.fromLTRB(16, 8, 16, 28),
            children: [
              for (final habit in archived)
                Padding(
                  padding: const EdgeInsets.only(bottom: 10),
                  child: Material(
                    color: AppColors.of(context).card,
                    borderRadius: BorderRadius.circular(20),
                    child: ListTile(
                      title: Text(habit.name),
                      trailing: TextButton(
                        onPressed: () => _restore(context, ref, habit),
                        child: const Text('恢复'),
                      ),
                    ),
                  ),
                ),
            ],
          );
        },
        loading: () => const Center(child: CircularProgressIndicator()),
        error: (error, _) => Center(child: Text('$error')),
      ),
    );
  }

  Future<void> _restore(BuildContext context, WidgetRef ref, HabitCardData habit) async {
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text('恢复习惯'),
        content: Text('恢复「${habit.name}」后，它会回到首页。打卡记录保留。'),
        actions: [
          TextButton(onPressed: () => Navigator.pop(context, false), child: const Text('取消')),
          FilledButton(onPressed: () => Navigator.pop(context, true), child: const Text('恢复')),
        ],
      ),
    );
    if (confirmed != true || !context.mounted) {
      return;
    }
    await ref.read(habitRepositoryProvider).setArchived(habit.id, false);
    ref.invalidate(homeHabitsProvider);
    if (context.mounted) {
      showAppNotice(context, '已恢复', kind: AppNoticeKind.success);
    }
  }
}
