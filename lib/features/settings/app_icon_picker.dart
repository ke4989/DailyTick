import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:habitdone/data/launcher_icons.dart';
import 'package:habitdone/features/common/app_notice.dart';
import 'package:habitdone/features/settings/app_icon_controller.dart';
import 'package:habitdone/theme/app_theme.dart';
import 'package:material_ui/material_ui.dart';

class AppIconPicker extends ConsumerStatefulWidget {
  const AppIconPicker({super.key});
  @override
  ConsumerState<AppIconPicker> createState() => _AppIconPickerState();
}

class _AppIconPickerState extends ConsumerState<AppIconPicker>
    with WidgetsBindingObserver {
  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addObserver(this);
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (mounted) ref.read(launcherIconProvider.notifier).refresh();
    });
  }

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    if (state == AppLifecycleState.resumed) {
      ref.read(launcherIconProvider.notifier).refresh();
    }
  }

  @override
  void dispose() {
    WidgetsBinding.instance.removeObserver(this);
    super.dispose();
  }

  Future<void> _select(AppLauncherIcon icon) async {
    try {
      await ref.read(launcherIconProvider.notifier).select(icon);
    } catch (_) {
      if (mounted && !ref.read(launcherIconProvider).hasError) {
        showAppNotice(context, '切换应用图标失败，请重试', kind: AppNoticeKind.error);
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    ref.listen(launcherIconProvider, (previous, next) {
      if (next.hasError && !next.isLoading && next.error != previous?.error) {
        showAppNotice(context, '无法读取应用图标，请重试', kind: AppNoticeKind.error);
      }
    });
    final state = ref.watch(launcherIconProvider);
    final choice = launcherIconChoice(state);
    final selected = choice?.icon;
    final busy = state.isLoading || choice?.busy == true;
    final colors = AppColors.of(context);
    return Padding(
      padding: const EdgeInsets.only(bottom: AppIconLayout.sectionGap),
      child: Material(
        color: colors.card,
        borderRadius: BorderRadius.circular(AppIconLayout.cardRadius),
        child: Padding(
          padding: const EdgeInsets.all(AppIconLayout.padding),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  for (final icon in AppLauncherIcon.values) ...[
                    if (icon != AppLauncherIcon.values.first)
                      const SizedBox(width: AppIconLayout.gap),
                    Flexible(
                      child: ConstrainedBox(
                        constraints: const BoxConstraints(
                          maxWidth: AppIconLayout.choiceExtent,
                        ),
                        child: AspectRatio(
                          aspectRatio: 1,
                          child: Semantics(
                            label: icon.accessibleName,
                            button: true,
                            selected: selected == icon,
                            enabled: !busy,
                            onTap: busy ? null : () => _select(icon),
                            child: ExcludeSemantics(
                              child: InkWell(
                                borderRadius: BorderRadius.circular(
                                  AppIconLayout.choiceRadius,
                                ),
                                onTap: busy ? null : () => _select(icon),
                                child: AnimatedContainer(
                                  duration: stateChangeDuration,
                                  padding: const EdgeInsets.all(
                                    AppIconLayout.gap,
                                  ),
                                  decoration: BoxDecoration(
                                    color: selected == icon
                                        ? colors.chipFill
                                        : colors.card,
                                    borderRadius: BorderRadius.circular(
                                      AppIconLayout.choiceRadius,
                                    ),
                                    border: Border.all(
                                      color: selected == icon
                                          ? colors.chipSelectedBorder
                                          : Colors.transparent,
                                      width: AppIconLayout.selectionStroke,
                                    ),
                                  ),
                                  child: Image.asset(
                                    icon.previewAsset,
                                    fit: BoxFit.contain,
                                  ),
                                ),
                              ),
                            ),
                          ),
                        ),
                      ),
                    ),
                  ],
                ],
              ),
            ],
          ),
        ),
      ),
    );
  }
}
