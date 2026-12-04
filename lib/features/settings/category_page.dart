import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:habitdone/features/common/app_notice.dart';
import 'package:habitdone/features/home/home_controller.dart';
import 'package:habitdone/theme/app_theme.dart';
import 'package:material_ui/material_ui.dart';

class CategoryPage extends ConsumerWidget {
  const CategoryPage({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final categories = ref.watch(categoriesProvider);
    return Scaffold(
      backgroundColor: AppColors.of(context).page,
      appBar: AppBar(backgroundColor: AppColors.of(context).page, elevation: 0, title: const Text('分类管理')),
      body: categories.when(
        data: (items) => ListView(
          padding: const EdgeInsets.fromLTRB(16, 8, 16, 28),
          children: [
            for (final item in items)
              ListTile(
                title: Text(item.name),
                trailing: IconButton(
                  icon: const Icon(Icons.delete_outline),
                  onPressed: () async {
                    await ref.read(habitRepositoryProvider).deleteCategory(item.id);
                    ref.invalidate(categoriesProvider);
                    ref.invalidate(homeHabitsProvider);
                  },
                ),
              ),
            TextButton(
              onPressed: () async {
                final name = await showDialog<String>(
                  context: context,
                  builder: (context) {
                    final controller = TextEditingController();
                    return AlertDialog(
                      title: const Text('新分类'),
                      content: TextField(controller: controller, autofocus: true),
                      actions: [
                        TextButton(onPressed: () => Navigator.pop(context), child: const Text('取消')),
                        FilledButton(
                          onPressed: () => Navigator.pop(context, controller.text.trim()),
                          child: const Text('添加'),
                        ),
                      ],
                    );
                  },
                );
                if (name == null || name.isEmpty) {
                  return;
                }
                await ref.read(habitRepositoryProvider).addCategory(name);
                ref.invalidate(categoriesProvider);
                if (context.mounted) {
                  showAppNotice(context, '已添加', kind: AppNoticeKind.success);
                }
              },
              child: const Text('添加分类'),
            ),
          ],
        ),
        loading: () => const Center(child: CircularProgressIndicator()),
        error: (error, _) => Center(child: Text('$error')),
      ),
    );
  }
}
