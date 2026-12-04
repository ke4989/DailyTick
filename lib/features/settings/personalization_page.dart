import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:habitdone/domain/app_ui.dart';
import 'package:habitdone/domain/check_in.dart';
import 'package:habitdone/features/home/done_button.dart';
import 'package:habitdone/features/home/habit_heatmap.dart';
import 'package:habitdone/features/home/home_controller.dart';
import 'package:habitdone/features/home/week_board.dart';
import 'package:habitdone/theme/app_theme.dart';
import 'package:material_ui/material_ui.dart';

class PersonalizationPage extends ConsumerWidget {
  const PersonalizationPage({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final ui = ref.watch(appUiProvider).value ?? AppUi.fallback;
    return DefaultTabController(
      length: 2,
      child: Scaffold(
        backgroundColor: AppColors.of(context).page,
        appBar: AppBar(
          backgroundColor: AppColors.of(context).page,
          elevation: 0,
          title: const Text('个性化'),
          bottom: const TabBar(
            tabs: [
              Tab(text: '年视图'),
              Tab(text: '周视图'),
            ],
          ),
        ),
        body: Column(
          children: [
            Padding(
              padding: const EdgeInsets.fromLTRB(16, 8, 16, 0),
              child: _ChoiceRow(
                '首页卡片',
                ui.homeBoard != 'week',
                '年视图',
                '周视图',
                (year) => ref.read(appUiProvider.notifier).save(ui.copyWith(homeBoard: year ? 'year' : 'week')),
              ),
            ),
            Expanded(
              child: TabBarView(
                children: [
                  _YearTab(ui: ui),
                  _WeekTab(ui: ui),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _YearTab extends ConsumerWidget {
  const _YearTab({required this.ui});
  final AppUi ui;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    return ListView(
      padding: const EdgeInsets.fromLTRB(16, 12, 16, 28),
      children: [
        _SampleCard(ui: ui, year: true),
        _SwitchRow(
          '完成显示动画特效',
          ui.yearAnimation,
          (value) => ref.read(appUiProvider.notifier).save(ui.copyWith(yearAnimation: value)),
        ),
        _ChoiceRow(
          '网格默认色',
          ui.yearEmptyTheme,
          '主题色',
          '灰色',
          (value) => ref.read(appUiProvider.notifier).save(ui.copyWith(yearEmptyTheme: value)),
        ),
        _SwitchRow(
          '完成切换背景色',
          ui.yearCompleteBackground,
          (value) => ref.read(appUiProvider.notifier).save(ui.copyWith(yearCompleteBackground: value)),
        ),
        _SwitchRow(
          '显示阴影',
          ui.yearShadow,
          (value) => ref.read(appUiProvider.notifier).save(ui.copyWith(yearShadow: value)),
        ),
      ],
    );
  }
}

class _WeekTab extends ConsumerWidget {
  const _WeekTab({required this.ui});
  final AppUi ui;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    return ListView(
      padding: const EdgeInsets.fromLTRB(16, 12, 16, 28),
      children: [
        _SampleCard(ui: ui, year: false),
        _ChoiceRow(
          '默认网格形状',
          !ui.weekEmptyRound,
          '方形',
          '圆形',
          (square) => ref.read(appUiProvider.notifier).save(ui.copyWith(weekEmptyRound: !square)),
        ),
        _ChoiceRow(
          '完成网格形状',
          !ui.weekDoneRound,
          '方形',
          '圆形',
          (square) => ref.read(appUiProvider.notifier).save(ui.copyWith(weekDoneRound: !square)),
        ),
        _ChoiceRow(
          '完成网格尺寸',
          !ui.weekDoneLarge,
          '正常',
          '大',
          (normal) => ref.read(appUiProvider.notifier).save(ui.copyWith(weekDoneLarge: !normal)),
        ),
        _ChoiceRow(
          '当日网格尺寸',
          !ui.weekTodayLarge,
          '正常',
          '大',
          (normal) => ref.read(appUiProvider.notifier).save(ui.copyWith(weekTodayLarge: !normal)),
        ),
        _LabelRow(ui),
        _SwitchRow(
          '完成图标',
          ui.weekDoneIcon,
          (value) => ref.read(appUiProvider.notifier).save(ui.copyWith(weekDoneIcon: value)),
        ),
        _SwitchRow(
          '完成切换背景色',
          ui.weekCompleteBackground,
          (value) => ref.read(appUiProvider.notifier).save(ui.copyWith(weekCompleteBackground: value)),
        ),
        _SwitchRow(
          '显示阴影',
          ui.weekShadow,
          (value) => ref.read(appUiProvider.notifier).save(ui.copyWith(weekShadow: value)),
        ),
      ],
    );
  }
}

class _SampleCard extends StatelessWidget {
  const _SampleCard({required this.ui, required this.year});

  final AppUi ui;
  final bool year;

  @override
  Widget build(BuildContext context) {
    final colors = AppColors.of(context);
    final color = habitColor(0x5B7C99);
    final today = DateTime.now();
    final counts = {
      for (final offset in [0, 2, 3, 6, 9, 13]) localDayKey(today.subtract(Duration(days: offset))): 1,
    };
    final shadow = year ? ui.yearShadow : ui.weekShadow;
    return Container(
      margin: const EdgeInsets.only(bottom: 14),
      padding: const EdgeInsets.fromLTRB(12, 12, 12, 14),
      decoration: BoxDecoration(
        color: colors.card,
        borderRadius: BorderRadius.circular(24),
        boxShadow: shadow
            ? const [BoxShadow(color: Color(0x14000000), blurRadius: 16, offset: Offset(0, 6))]
            : const [],
      ),
      child: Column(
        children: [
          year
              ? HabitHeatmap(
                  today: today,
                  startDay: today.subtract(const Duration(days: 140)),
                  endDay: null,
                  counts: counts,
                  target: 1,
                  color: color,
                  weekStart: DateTime.monday,
                  tintEmpty: ui.yearEmptyTheme,
                  colorCompleted: ui.yearCompleteBackground,
                )
              : WeekBoard(
                  today: today,
                  weekStart: DateTime.monday,
                  counts: counts,
                  target: 1,
                  color: color,
                  ui: ui,
                  startDay: today.subtract(const Duration(days: 30)),
                  endDay: null,
                ),
          const SizedBox(height: 12),
          Row(
            children: [
              Container(
                width: 48,
                height: 48,
                alignment: Alignment.center,
                decoration: BoxDecoration(
                  color: habitTint(color, 0.38),
                  borderRadius: BorderRadius.circular(16),
                ),
                child: const Text('📖', style: TextStyle(fontSize: 24)),
              ),
              const SizedBox(width: 12),
              const Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text('阅读', style: TextStyle(fontSize: 17, fontWeight: FontWeight.w600)),
                    Text('每天 1 次', style: TextStyle(fontSize: 12, color: Color(0xFF8E8E93))),
                  ],
                ),
              ),
              IgnorePointer(
                child: DoneButton(done: counts.isNotEmpty, color: color, count: 1, target: 1, onPressed: _noop),
              ),
            ],
          ),
        ],
      ),
    );
  }
}

void _noop() {}

class _SwitchRow extends StatelessWidget {
  const _SwitchRow(this.label, this.value, this.onChanged);
  final String label;
  final bool value;
  final ValueChanged<bool> onChanged;

  @override
  Widget build(BuildContext context) {
    return _Card(
      child: SwitchListTile(
        contentPadding: const EdgeInsets.symmetric(horizontal: 12),
        title: Text(label),
        value: value,
        onChanged: onChanged,
      ),
    );
  }
}

class _ChoiceRow extends StatelessWidget {
  const _ChoiceRow(this.label, this.firstSelected, this.first, this.second, this.onFirst);
  final String label;
  final bool firstSelected;
  final String first;
  final String second;
  final ValueChanged<bool> onFirst;

  @override
  Widget build(BuildContext context) {
    return _Card(
      child: ListTile(
        title: Text(label),
        trailing: SegmentedButton<bool>(
          showSelectedIcon: false,
          segments: [
            ButtonSegment(value: true, label: Text(first)),
            ButtonSegment(value: false, label: Text(second)),
          ],
          selected: {firstSelected},
          onSelectionChanged: (value) => onFirst(value.single),
        ),
      ),
    );
  }
}

class _LabelRow extends ConsumerWidget {
  const _LabelRow(this.ui);
  final AppUi ui;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    return _Card(
      child: ListTile(
        title: const Text('网格显示'),
        trailing: SegmentedButton<String>(
          showSelectedIcon: false,
          segments: const [
            ButtonSegment(value: 'none', label: Text('无')),
            ButtonSegment(value: 'week', label: Text('周')),
            ButtonSegment(value: 'date', label: Text('日期')),
          ],
          selected: {ui.weekLabel},
          onSelectionChanged: (value) {
            ref.read(appUiProvider.notifier).save(ui.copyWith(weekLabel: value.single));
          },
        ),
      ),
    );
  }
}

class _Card extends StatelessWidget {
  const _Card({required this.child});
  final Widget child;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 10),
      child: Material(color: AppColors.of(context).card, borderRadius: BorderRadius.circular(20), child: child),
    );
  }
}
