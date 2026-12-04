import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:habitdone/domain/app_ui.dart';
import 'package:habitdone/features/home/home_controller.dart';
import 'package:habitdone/theme/app_theme.dart';
import 'package:material_ui/material_ui.dart';

class ThemePage extends ConsumerWidget {
  const ThemePage({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final ui = ref.watch(appUiProvider).value ?? AppUi.fallback;
    final colors = AppColors.of(context);
    return Scaffold(
      backgroundColor: colors.page,
      appBar: AppBar(title: const Text('主题外观')),
      body: ListView(
        padding: const EdgeInsets.all(16),
        children: [
          for (final entry in const [('light', '浅色模式'), ('dark', '深色模式'), ('system', '跟随系统')])
            Padding(
              padding: const EdgeInsets.only(bottom: 10),
              child: Material(
                color: colors.card,
                borderRadius: BorderRadius.circular(20),
                child: ListTile(
                  title: Text(entry.$2),
                  trailing: entry.$1 == ui.appearance ? Icon(Icons.check, color: colors.chipInk) : null,
                  onTap: () => ref.read(appUiProvider.notifier).save(ui.copyWith(appearance: entry.$1)),
                ),
              ),
            ),
        ],
      ),
    );
  }
}
