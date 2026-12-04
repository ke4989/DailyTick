import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:habitdone/features/common/app_notice.dart';
import 'package:habitdone/features/home/home_controller.dart';
import 'package:habitdone/features/settings/backup_flow.dart';
import 'package:habitdone/theme/app_theme.dart';
import 'package:material_ui/material_ui.dart';

/// Read-only check. The original repair steps were not recovered, so this
/// does not change stored records.
class DiagnosisPage extends ConsumerWidget {
  const DiagnosisPage({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    return Scaffold(
      backgroundColor: AppColors.of(context).page,
      appBar: AppBar(backgroundColor: AppColors.of(context).page, elevation: 0, title: const Text('异常修复')),
      body: Center(
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            FilledButton(
              style: FilledButton.styleFrom(
                backgroundColor: AppColors.of(context).card,
                foregroundColor: AppColors.of(context).ink,
                padding: const EdgeInsets.symmetric(horizontal: 28, vertical: 18),
                shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(18)),
              ),
              onPressed: () async {
                final report = await runBusy(context, '正在检查…', () {
                  return ref.read(habitRepositoryProvider).diagnose();
                });
                if (!context.mounted) {
                  return;
                }
                showAppNotice(
                  context,
                  '习惯 ${report.habits}，打卡 ${report.checks}，小记 ${report.notes}。'
                  '未关联打卡 ${report.orphanChecks}，未关联小记 ${report.orphanNotes}。未修改数据。',
                );
              },
              child: const Text('开始检查'),
            ),
            const SizedBox(height: 18),
            const Text(
              '如遇到数据异常等问题可尝试检测修复',
              style: TextStyle(color: Color(0xFF8E8E93)),
            ),
          ],
        ),
      ),
    );
  }
}
