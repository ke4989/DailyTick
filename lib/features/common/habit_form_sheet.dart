import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:habitdone/data/habit_repository.dart';
import 'package:habitdone/domain/habit_report.dart';
import 'package:habitdone/features/common/app_notice.dart';
import 'package:habitdone/features/common/keyboard_lift.dart';
import 'package:habitdone/features/common/soft_chip.dart';
import 'package:habitdone/features/detail/color_picker.dart';
import 'package:habitdone/features/home/home_controller.dart';
import 'package:habitdone/features/home/undo_dialog.dart';
import 'package:habitdone/theme/app_theme.dart';
import 'package:material_ui/material_ui.dart';

class HabitDraft {
  const HabitDraft({
    required this.name,
    required this.description,
    required this.emoji,
    required this.color,
    required this.dailyTarget,
    required this.periodKind,
    required this.periodTarget,
    required this.categoryId,
    required this.startDay,
    required this.endDay,
  });

  final String name;
  final String description;
  final String emoji;
  final int color;
  final int dailyTarget;
  final String periodKind;
  final int periodTarget;
  final int? categoryId;
  final DateTime startDay;
  final DateTime? endDay;
}

Future<HabitDraft?> showHabitForm(
  BuildContext context, {
  HabitCardData? habit,
  int? suggestedColor,
}) {
  return showModalBottomSheet<HabitDraft>(
    context: context,
    isScrollControlled: true,
    backgroundColor: AppColors.of(context).card,
    builder: (context) => HabitFormSheet(habit: habit, suggestedColor: suggestedColor),
  );
}

class HabitFormSheet extends ConsumerStatefulWidget {
  const HabitFormSheet({this.habit, this.suggestedColor, super.key});

  final HabitCardData? habit;
  final int? suggestedColor;

  @override
  ConsumerState<HabitFormSheet> createState() => _HabitFormSheetState();
}

class _HabitFormSheetState extends ConsumerState<HabitFormSheet> {
  late final TextEditingController _name;
  late final TextEditingController _description;
  late final TextEditingController _emoji;
  late final TextEditingController _newCategory;
  late int _target;
  late int _color;
  late String _periodKind;
  late int _periodTarget;
  int? _categoryId;
  late DateTime _start;
  DateTime? _end;
  List<HabitCategory> _categories = const [];

  @override
  void initState() {
    super.initState();
    final habit = widget.habit;
    final today = DateTime.now();
    _name = TextEditingController(text: habit?.name ?? '');
    _description = TextEditingController(text: habit?.description ?? '');
    _emoji = TextEditingController(text: habit?.emoji ?? '⭐');
    _newCategory = TextEditingController();
    _target = habit?.target ?? 1;
    _color = habit?.color ?? widget.suggestedColor ?? habitPresetColors.first;
    _periodKind = habit?.periodKind ?? '';
    _periodTarget = (habit?.periodTarget ?? 0) > 0 ? habit!.periodTarget : 3;
    _categoryId = habit?.categoryId;
    _start = habit?.startDay ?? DateTime(today.year, today.month, today.day);
    _end = habit?.endDay;
    _reloadCategories();
  }

  @override
  void dispose() {
    _name.dispose();
    _description.dispose();
    _emoji.dispose();
    _newCategory.dispose();
    super.dispose();
  }

  Future<void> _reloadCategories() async {
    final rows = await ref.read(habitRepositoryProvider).categories();
    if (mounted) {
      setState(() => _categories = rows);
    }
  }

  @override
  Widget build(BuildContext context) {
    return KeyboardLift(
      child: Padding(
        padding: const EdgeInsets.fromLTRB(20, 16, 20, 16),
        child: SingleChildScrollView(
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Text(
                widget.habit == null ? '新习惯' : '编辑习惯',
                style: const TextStyle(fontSize: 20, fontWeight: FontWeight.w700),
              ),
              const SizedBox(height: 12),
              TextField(
                controller: _name,
                decoration: const InputDecoration(hintText: '名称'),
              ),
              const SizedBox(height: 8),
              TextField(
                controller: _description,
                minLines: 1,
                maxLines: 4,
                decoration: const InputDecoration(labelText: '描述（可选）'),
              ),
              const SizedBox(height: 8),
              TextField(
                controller: _emoji,
                decoration: const InputDecoration(hintText: '表情'),
              ),
              const SizedBox(height: 14),
              const Text('主题色', style: TextStyle(fontSize: 13, color: Color(0xFF8E8E93))),
              const SizedBox(height: 8),
              ThemeColorField(value: _color, onChanged: (value) => setState(() => _color = value)),
              const SizedBox(height: 8),
              const SizedBox(height: 8),
              const Text('分类', style: TextStyle(fontSize: 13, color: Color(0xFF8E8E93))),
              const SizedBox(height: 8),
              Wrap(
                spacing: 8,
                runSpacing: 8,
                children: [
                  SoftChip(
                    label: '未分类',
                    selected: _categoryId == null,
                    onSelected: (_) => setState(() => _categoryId = null),
                  ),
                  for (final category in _categories)
                    SoftChip(
                      label: category.name,
                      selected: _categoryId == category.id,
                      onSelected: (_) => setState(() => _categoryId = category.id),
                    ),
                ],
              ),
              Row(
                children: [
                  Expanded(
                    child: TextField(
                      controller: _newCategory,
                      decoration: const InputDecoration(hintText: '新分类'),
                    ),
                  ),
                  TextButton(onPressed: _addCategory, child: const Text('添加')),
                ],
              ),
              const SizedBox(height: 8),
              const Text('周期目标', style: TextStyle(fontSize: 13, color: Color(0xFF8E8E93))),
              const SizedBox(height: 8),
              Wrap(
                spacing: 8,
                children: [
                  for (final item in const [('无', ''), ('每周', 'week'), ('每月', 'month')])
                    SoftChip(
                      label: item.$1,
                      selected: _periodKind == item.$2,
                      onSelected: (_) => setState(() => _periodKind = item.$2),
                    ),
                ],
              ),
              if (_periodKind.isNotEmpty)
                Row(
                  children: [
                    Text(_periodKind == 'week' ? '每周达标天数' : '每月达标天数'),
                    const Spacer(),
                    IconButton(
                      onPressed: _periodTarget > 1 ? () => setState(() => _periodTarget -= 1) : null,
                      icon: const Icon(Icons.remove),
                    ),
                    Text('$_periodTarget'),
                    IconButton(
                      onPressed: () => setState(() => _periodTarget += 1),
                      icon: const Icon(Icons.add),
                    ),
                  ],
                ),
              Row(
                children: [
                  const Text('每日目标'),
                  const Spacer(),
                  IconButton(
                    onPressed: _target > 1 ? () => setState(() => _target -= 1) : null,
                    icon: const Icon(Icons.remove),
                  ),
                  Text('$_target'),
                  IconButton(
                    onPressed: () => setState(() => _target += 1),
                    icon: const Icon(Icons.add),
                  ),
                ],
              ),
              _DateRow(
                label: '开始',
                value: _date(_start),
                onPick: () => _pickStart(),
              ),
              _DateRow(
                label: '结束',
                value: _end == null ? '长期' : _date(_end!),
                onPick: () => _pickEnd(),
                onClear: _end == null ? null : () => setState(() => _end = null),
              ),
              const SizedBox(height: 12),
              FilledButton(
                style: FilledButton.styleFrom(backgroundColor: habitColor(_color)),
                onPressed: _save,
                child: const Text('保存'),
              ),
            ],
          ),
        ),
      ),
    );
  }

  Future<void> _pickStart() async {
    final picked = await _pick(_start);
    if (picked != null) {
      setState(() => _start = picked);
    }
  }

  Future<void> _pickEnd() async {
    final picked = await _pick(_end ?? _start);
    if (picked != null) {
      setState(() => _end = picked);
    }
  }

  Future<DateTime?> _pick(DateTime initial) {
    return showDatePicker(
      context: context,
      initialDate: initial,
      firstDate: DateTime(2020),
      lastDate: DateTime(2100),
    );
  }

  Future<void> _save() async {
    final name = _name.text.trim();
    if (name.isEmpty) {
      showAppNotice(context, '请填写名称', kind: AppNoticeKind.warning);
      return;
    }
    final start = DateTime(_start.year, _start.month, _start.day);
    final end = _end == null ? null : DateTime(_end!.year, _end!.month, _end!.day);
    if (end != null && end.isBefore(start)) {
      showAppNotice(context, '结束日期不能早于开始日期', kind: AppNoticeKind.warning);
      return;
    }
    final habit = widget.habit;
    if (habit != null) {
      final outside = habit.counts.keys.where((key) {
        return !dayInHabit(day: DateTime.parse(key), start: start, end: end);
      }).length;
      if (outside > 0) {
        final confirmed = await showUndoCheckInDialog(
          context,
          title: '调整期限',
          message: '有 $outside 天的打卡会留在记录里，但不再计入统计。',
          confirmText: '仍然保存',
        );
        if (confirmed != true || !mounted) {
          return;
        }
      }
    }
    if (!mounted) {
      return;
    }
    Navigator.of(context).pop(
      HabitDraft(
        name: name,
        description: _description.text.trim(),
        emoji: _emoji.text.trim().isEmpty ? '⭐' : _emoji.text.trim(),
        color: _color,
        dailyTarget: _target,
        periodKind: _periodKind,
        periodTarget: _periodKind.isEmpty ? 0 : _periodTarget,
        categoryId: _categoryId,
        startDay: start,
        endDay: end,
      ),
    );
  }

  Future<void> _addCategory() async {
    final name = _newCategory.text.trim();
    if (name.isEmpty) {
      return;
    }
    final id = await ref.read(habitRepositoryProvider).addCategory(name);
    _newCategory.clear();
    await _reloadCategories();
    if (mounted) {
      setState(() => _categoryId = id);
    }
  }
}

class _DateRow extends StatelessWidget {
  const _DateRow({
    required this.label,
    required this.value,
    required this.onPick,
    this.onClear,
  });

  final String label;
  final String value;
  final VoidCallback onPick;
  final VoidCallback? onClear;

  @override
  Widget build(BuildContext context) {
    return Row(
      children: [
        SizedBox(width: 42, child: Text(label)),
        Expanded(child: Text(value)),
        TextButton(onPressed: onPick, child: const Text('选择')),
        if (onClear != null) TextButton(onPressed: onClear, child: const Text('长期')),
      ],
    );
  }
}

String _date(DateTime day) => '${day.year}/${day.month}/${day.day}';
