import 'package:flutter/foundation.dart';
import 'package:habitdone/features/settings/storage_protection_page.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:habitdone/domain/app_ui.dart';
import 'package:habitdone/features/common/app_notice.dart';
import 'package:habitdone/features/detail/color_picker.dart';
import 'package:habitdone/features/home/home_controller.dart';
import 'package:habitdone/features/settings/app_icon_page.dart';
import 'package:habitdone/features/settings/theme_page.dart';
import 'package:habitdone/features/settings/widget_management_page.dart';
import 'package:habitdone/theme/app_theme.dart';
import 'package:material_ui/material_ui.dart';

const themeAppearanceEntry = (label: '主题外观', page: ThemePage());

class PreferencesPage extends ConsumerWidget {
  const PreferencesPage({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final ui = ref.watch(appUiProvider).value ?? AppUi.fallback;
    final weekStart = ref.watch(weekStartProvider).value ?? DateTime.monday;
    final showNumbers = ref.watch(showCheckNumbersProvider).value ?? true;
    return Scaffold(
      backgroundColor: AppColors.of(context).page,
      appBar: AppBar(
        backgroundColor: AppColors.of(context).page,
        elevation: 0,
        title: const Text('偏好设置'),
      ),
      body: ListView(
        padding: const EdgeInsets.fromLTRB(16, 8, 16, 28),
        children: [
          _Row(
            title: themeAppearanceEntry.label,
            trailing: const Icon(Icons.chevron_right),
            onTap: () => Navigator.of(context).push(
              MaterialPageRoute<void>(
                builder: (_) => themeAppearanceEntry.page,
              ),
            ),
          ),
          if (!kIsWeb && defaultTargetPlatform == TargetPlatform.android) ...[
            _Row(
              title: '应用图标',
              trailing: const Icon(Icons.chevron_right),
              onTap: () => Navigator.of(context).push(
                MaterialPageRoute<void>(builder: (_) => const AppIconPage()),
              ),
            ),
            _Row(
              title: '桌面小部件',
              trailing: const Icon(Icons.chevron_right),
              onTap: () => Navigator.of(context).push(
                MaterialPageRoute<void>(
                  builder: (_) => const WidgetManagementPage(),
                ),
              ),
            ),
          ],
          _Row(
            title: '收纳区身份验证',
            trailing: const Icon(Icons.chevron_right),
            onTap: () => Navigator.of(context).push(
              MaterialPageRoute<void>(
                builder: (_) => const StorageProtectionPage(),
              ),
            ),
          ),
          _Row(
            title: '应用颜色',
            trailing: Container(
              width: 22,
              height: 22,
              decoration: BoxDecoration(
                color: habitColor(ui.accent),
                shape: BoxShape.circle,
              ),
            ),
            onTap: () => showModalBottomSheet<void>(
              context: context,
              backgroundColor: AppColors.of(context).card,
              builder: (context) => const _AccentSheet(),
            ),
          ),
          _Row(
            title: '显示首页顶部习惯总览',
            trailing: Switch(
              value: ui.showHomeOverview,
              onChanged: (value) => ref
                  .read(appUiProvider.notifier)
                  .save(ui.copyWith(showHomeOverview: value)),
            ),
          ),
          _Row(
            title: '详情卡片统一排序',
            subtitle: '关闭后，每个习惯可单独调整卡片顺序',
            trailing: Switch(
              value: ref.watch(
                detailCardOrdersProvider.select(
                  (state) => state.value?.unified ?? true,
                ),
              ),
              onChanged: (value) async {
                try {
                  await ref
                      .read(habitRepositoryProvider)
                      .setUnifiedDetailCardOrder(value);
                } catch (_) {
                  if (context.mounted) {
                    showAppNotice(
                      context,
                      '没有保存排序设置',
                      kind: AppNoticeKind.error,
                    );
                  }
                }
              },
            ),
          ),
          _Row(
            title: '补打卡确认',
            subtitle: '通过日历打卡时弹窗确认',
            trailing: Switch(
              value: ui.confirmBackfill,
              onChanged: (value) => ref
                  .read(appUiProvider.notifier)
                  .save(ui.copyWith(confirmBackfill: value)),
            ),
          ),
          _Row(
            title: '取消打卡确认',
            subtitle: '取消打卡时弹窗确认',
            trailing: Switch(
              value: ui.confirmUndo,
              onChanged: (value) => ref
                  .read(appUiProvider.notifier)
                  .save(ui.copyWith(confirmUndo: value)),
            ),
          ),
          _Row(
            title: '一周开始',
            trailing: DropdownButton<int>(
              value: weekStart,
              underline: const SizedBox.shrink(),
              items: [
                for (var day = DateTime.monday; day <= DateTime.sunday; day++)
                  DropdownMenuItem(value: day, child: Text(_weekday(day))),
              ],
              onChanged: (value) {
                if (value != null) {
                  ref.read(weekStartProvider.notifier).setWeekStart(value);
                }
              },
            ),
          ),
          _Row(
            title: '显示打卡数字',
            trailing: Switch(
              value: showNumbers,
              onChanged: (value) =>
                  ref.read(showCheckNumbersProvider.notifier).setValue(value),
            ),
          ),
        ],
      ),
    );
  }
}

class _AccentSheet extends ConsumerWidget {
  const _AccentSheet();

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final accent =
        ref.watch(appUiProvider).value?.accent ?? AppUi.fallback.accent;
    return Padding(
      padding: const EdgeInsets.fromLTRB(20, 20, 20, 28),
      child: ThemeColorField(
        value: accent,
        presets: appAccentPresets,
        onChanged: (value) {
          final current = ref.read(appUiProvider).value ?? AppUi.fallback;
          ref
              .read(appUiProvider.notifier)
              .save(current.copyWith(accent: value));
        },
      ),
    );
  }
}

String _weekday(int day) {
  const names = ['周一', '周二', '周三', '周四', '周五', '周六', '周日'];
  return names[day - 1];
}

class _Row extends StatelessWidget {
  const _Row({
    required this.title,
    required this.trailing,
    this.subtitle,
    this.onTap,
  });

  final String title;
  final String? subtitle;
  final Widget trailing;
  final VoidCallback? onTap;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 10),
      child: Material(
        color: AppColors.of(context).card,
        borderRadius: BorderRadius.circular(20),
        child: ListTile(
          onTap: onTap,
          title: Text(title),
          subtitle: subtitle == null ? null : Text(subtitle!),
          trailing: trailing,
        ),
      ),
    );
  }
}
