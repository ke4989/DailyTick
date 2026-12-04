import 'package:habitdone/data/backup_merge.dart';
import 'package:habitdone/data/local_backup.dart';
import 'package:habitdone/theme/app_theme.dart';
import 'package:material_ui/material_ui.dart';

class ImportPreviewPage extends StatefulWidget {
  const ImportPreviewPage({super.key, required this.analysis,
    this.warnings = const [],
    this.beforeAnalysis,
    this.onConfirm,
  });

  final ImportAnalysis analysis;
  final List<String> warnings;
  final Widget? beforeAnalysis;
  final ValueChanged<ImportSelection>? onConfirm;

  @override
  State<ImportPreviewPage> createState() => _ImportPreviewPageState();
}

class _ImportPreviewPageState extends State<ImportPreviewPage> {
  final _actions = <int, HabitAction>{};
  final _targets = <int, int?>{};
  final _notes = <String, NoteChoice>{};

  ImportDecisions get _decisions => ImportDecisions(
    actions: Map<int, HabitAction>.from(_actions),
    mergeTargets: {
      for (final entry in _targets.entries)
        if (entry.value != null) entry.key: entry.value!,
    },
    noteChoices: Map<String, NoteChoice>.from(_notes),
  );

  bool get _ready {
    for (final conflict in widget.analysis.conflicts) {
      final action = _actions[conflict.backup.id] ?? defaultConflictAction(conflict);
      final target = _targets[conflict.backup.id];
      final known = target != null && widget.analysis.habits.any((habit) => habit.id == target);
      if (action == HabitAction.merge && !known) {
        return false;
      }
    }
    return true;
  }

  @override
  Widget build(BuildContext context) {
    final analysis = widget.analysis;
    final plan = buildImportPlan(analysis, _decisions);
    return Scaffold(
      backgroundColor: AppColors.of(context).page,
      appBar: AppBar(backgroundColor: AppColors.of(context).page, elevation: 0, title: const Text('导入预览')),
      body: Column(
        children: [
          Expanded(
            child: ListView(
              padding: const EdgeInsets.fromLTRB(16, 8, 16, 16),
              children: [
                if (widget.beforeAnalysis != null) widget.beforeAnalysis!,
                if (widget.warnings.isNotEmpty) ...[
                  const _Heading('原应用迁移范围'),
                  _Card(
                    child: Padding(
                      padding: const EdgeInsets.all(16),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          for (final message in widget.warnings)
                            Padding(
                              padding: const EdgeInsets.only(bottom: 8),
                              child: Text(message),
                            ),
                        ],
                      ),
                    ),
                  ),
                ],
                if (analysis.freshHabits.isNotEmpty) ...[
                  const _Heading('将新增'),
                  for (final habit in analysis.freshHabits)
                    _Card(
                      child: ListTile(
                        title: Text(habit.name.isEmpty
                              ? '${habit.emoji} 未命名习惯'
                              : habit.name),
                        subtitle: Text('${_checkCount(analysis.backup, habit.id)} 天打卡会写入新习惯'),
                      ),
                    ),
                ],
                if (analysis.autoMerges.isNotEmpty) ...[
                  const _Heading('将合并'),
                  for (final row in analysis.autoMerges)
                    _MergeCard(
                      backup: row.backup,
                      local: row.local,
                      analysis: analysis,
                      notes: _notes,
                      onNote: (key, choice) => setState(() => _notes[key] = choice),
                    ),
                ],
                if (analysis.conflicts.isNotEmpty) ...[
                  const _Heading('需要选择'),
                  for (final conflict in analysis.conflicts)
                    _ConflictCard(
                      conflict: conflict,
                      analysis: analysis,
                      action: _actions[conflict.backup.id] ?? defaultConflictAction(conflict),
                      targetId: _targets[conflict.backup.id],
                      notes: _notes,
                      onAction: (action) => setState(() {
                        final id = conflict.backup.id;
                        final previous = _actions[id] ?? defaultConflictAction(conflict);
                        _actions[id] = action;
                        if (action != HabitAction.merge) {
                          _targets.remove(id);
                        } else if (previous != HabitAction.merge) {
                          _targets[id] = suggestedMergeTarget(conflict, analysis.habits);
                        }
                      }),
                      onTarget: (id) => setState(() => _targets[conflict.backup.id] = id),
                      onNote: (key, choice) => setState(() => _notes[key] = choice),
                    ),
                ],
                if (analysis.freshHabits.isEmpty &&
                    analysis.autoMerges.isEmpty &&
                    analysis.conflicts.isEmpty)
                  const Padding(
                    padding: EdgeInsets.only(top: 48),
                    child: Center(child: Text('这份备份里没有习惯')),
                  ),
              ],
            ),
          ),
          Material(
            color: AppColors.of(context).card,
            child: SafeArea(
              top: false,
              child: Padding(
                padding: const EdgeInsets.fromLTRB(16, 12, 16, 12),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    Text(
                      '新建 ${plan.freshHabits + plan.copiedHabits} 个 · 合并 ${plan.mergedHabits} 个 · '
                      '新增打卡 ${plan.insertedChecks} 天 · 更新 ${plan.raisedChecks} 天 · '
                      '小记冲突 ${plan.noteConflictDays} · 跳过 ${plan.skippedHabits} · '
                      '相同 ${analysis.duplicates.length}',
                      style: const TextStyle(fontSize: 13),
                    ),
                    if (plan.notesKeptLocal > 0)
                      Padding(
                        padding: const EdgeInsets.only(top: 4),
                        child: Text(
                          '其中 ${plan.notesKeptLocal} 天仍保留本地小记，备份内容不会导入',
                          style: const TextStyle(fontSize: 13, color: Color(0xFF8E8E93)),
                        ),
                      ),
                    const SizedBox(height: 10),
                    FilledButton(
                      onPressed: _ready
                          ? () {
                              final selection = ImportSelection(decisions: _decisions, stamp: importStamp(widget.analysis));
                              if (widget.onConfirm case final onConfirm?) {
                                onConfirm(selection);
                              } else {
                                Navigator.pop(context, selection);
                              }
                            }
                          : null,
                      child: const Text('确认导入'),
                    ),
                  ],
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }
}

int _checkCount(LocalBackup backup, int habitId) {
  return backup.checks.where((row) => row.habitId == habitId).length;
}

String _conflictLine(HabitConflict conflict) {
  final name = conflict.occupant.name;
  final days = conflict.occupantCheckDays;
  return switch (conflict.reason) {
    ConflictReason.uuid => '与当前「$name」标识相同，但内容不同。它有 $days 天记录',
    ConflictReason.identity => '与当前「$name」来自同一份旧备份，但内容不同。它有 $days 天记录',
    ConflictReason.occupiedId => '本地编号 ${conflict.occupant.id} 已被「$name」占用，它有 $days 天记录',
    ConflictReason.unverifiedOriginal => '「$name」的编号或创建时间相同，尚不能确认是同一习惯。默认新建副本，可能产生重复习惯。它有 $days 天记录',
  };
}

class _ConflictCard extends StatelessWidget {
  const _ConflictCard({
    required this.conflict,
    required this.analysis,
    required this.action,
    required this.targetId,
    required this.notes,
    required this.onAction,
    required this.onTarget,
    required this.onNote,
  });

  final HabitConflict conflict;
  final ImportAnalysis analysis;
  final HabitAction action;
  final int? targetId;
  final Map<String, NoteChoice> notes;
  final ValueChanged<HabitAction> onAction;
  final ValueChanged<int?> onTarget;
  final void Function(String key, NoteChoice choice) onNote;

  @override
  Widget build(BuildContext context) {
    final target = targetId == null
        ? null
        : analysis.habits.where((habit) => habit.id == targetId).firstOrNull;
    return _Card(
      child: Padding(
        padding: const EdgeInsets.fromLTRB(16, 14, 16, 14),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(conflict.backup.name, style: const TextStyle(fontSize: 16, fontWeight: FontWeight.w700)),
            const SizedBox(height: 4),
            Text('备份 ${conflict.backupCheckDays} 天打卡'),
            Text(_conflictLine(conflict)),
            if (conflict.sameCreatedHint != null)
              Text('另有同名习惯「${conflict.sameCreatedHint!.name}」，需要的话可以选它合并'),
            const SizedBox(height: 10),
            Wrap(
              spacing: 8,
              children: [
                ChoiceChip(
                  label: const Text('新建副本'),
                  selected: action == HabitAction.copy,
                  onSelected: (_) => onAction(HabitAction.copy),
                ),
                ChoiceChip(
                  label: const Text('合并记录'),
                  selected: action == HabitAction.merge,
                  onSelected: (_) => onAction(HabitAction.merge),
                ),
                ChoiceChip(
                  label: const Text('跳过'),
                  selected: action == HabitAction.skip,
                  onSelected: (_) => onAction(HabitAction.skip),
                ),
              ],
            ),
            if (action == HabitAction.merge) ...[
              const SizedBox(height: 8),
              DropdownButton<int>(
                isExpanded: true,
                hint: const Text('选择要合并到的习惯'),
                value: target == null ? null : targetId,
                items: [
                  for (final habit in analysis.habits)
                    DropdownMenuItem(value: habit.id, child: Text('${habit.emoji} ${habit.name}')),
                ],
                onChanged: onTarget,
              ),
              if (target == null)
                Padding(
                  padding: const EdgeInsets.only(top: 8),
                  child: Text(
                    conflict.reason == ConflictReason.uuid
                        ? '原来的合并目标已经不在，请重新选择'
                        : '请选择要合并到的习惯',
                  ),
                )
              else ...[
                if (conflict.reason == ConflictReason.uuid && target.id == conflict.occupant.id)
                  Padding(
                    padding: const EdgeInsets.only(top: 8),
                    child: Text('已预选标识相同的「${target.name}」'),
                  ),
                _MergeBody(
                  backup: conflict.backup,
                  local: target,
                  analysis: analysis,
                  notes: notes,
                  onNote: onNote,
                ),
              ],
            ],
            if (action == HabitAction.copy)
              const Padding(
                padding: EdgeInsets.only(top: 8),
                child: Text('会新建一条习惯，当前这条保持不变。名称仍用备份里的名称。'),
              ),
            if (action == HabitAction.skip)
              const Padding(
                padding: EdgeInsets.only(top: 8),
                child: Text('不导入这条习惯，以及它的打卡和小记。'),
              ),
          ],
        ),
      ),
    );
  }
}

class _MergeCard extends StatelessWidget {
  const _MergeCard({
    required this.backup,
    required this.local,
    required this.analysis,
    required this.notes,
    required this.onNote,
  });

  final BackupHabit backup;
  final LocalHabitSnapshot local;
  final ImportAnalysis analysis;
  final Map<String, NoteChoice> notes;
  final void Function(String key, NoteChoice choice) onNote;

  @override
  Widget build(BuildContext context) {
    return _Card(
      child: Padding(
        padding: const EdgeInsets.fromLTRB(16, 14, 16, 14),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(backup.name, style: const TextStyle(fontSize: 16, fontWeight: FontWeight.w700)),
            const SizedBox(height: 4),
            Text('与当前「${local.name}」合并'),
            _MergeBody(backup: backup, local: local, analysis: analysis, notes: notes, onNote: onNote),
          ],
        ),
      ),
    );
  }
}

class _MergeBody extends StatelessWidget {
  const _MergeBody({
    required this.backup,
    required this.local,
    required this.analysis,
    required this.notes,
    required this.onNote,
  });

  final BackupHabit backup;
  final LocalHabitSnapshot local;
  final ImportAnalysis analysis;
  final Map<String, NoteChoice> notes;
  final void Function(String key, NoteChoice choice) onNote;

  @override
  Widget build(BuildContext context) {
    final effect = previewMerge(
      local: local,
      backup: backup,
      localChecks: analysis.checks,
      backupChecks: analysis.backup.checks,
      localNotes: analysis.notes,
      backupNotes: analysis.backup.notes,
    );
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        const SizedBox(height: 6),
        Text('开始日期取较早的 ${effect.startDay}'),
        Text(effect.endDay == null ? '结束日期保持长期' : '结束日期取较晚的 ${effect.endDay}'),
        Text('新增 ${effect.insertedChecks} 天打卡，更新 ${effect.raisedChecks} 天'),
        const Text('名称、图标、颜色、分类、目标和归档状态保留当前习惯。'),
        if ((backup.description ?? '').isNotEmpty)
          Text(
            (local.description ?? '').trim().isEmpty
                ? '补入描述：${backup.description}'
                : '保留本地描述：${local.description}',
          ),
        if ((local.description ?? '').isNotEmpty &&
            (backup.description ?? '').isNotEmpty &&
            local.description != backup.description)
          Text('备份描述未替换本地：${backup.description}'),
        if (effect.dailyTargetDiffers)
          Text('双方每日目标不同，合并后保留当前目标 ${effect.localDailyTarget} 次，历史完成情况将按当前目标计算。'),
        if (effect.periodDiffers) const Text('双方周期目标不同，合并后保留当前设置。'),
        for (final conflict in effect.noteConflicts)
          _NoteConflict(
            conflict: conflict,
            choice: notes[noteChoiceKey(backup.id, local.id, conflict.dayKey)] ?? NoteChoice.keepLocal,
            onChanged: (choice) => onNote(noteChoiceKey(backup.id, local.id, conflict.dayKey), choice),
          ),
      ],
    );
  }
}

class _NoteConflict extends StatelessWidget {
  const _NoteConflict({
    required this.conflict,
    required this.choice,
    required this.onChanged,
  });

  final NoteConflict conflict;
  final NoteChoice choice;
  final ValueChanged<NoteChoice> onChanged;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.only(top: 10),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text('${conflict.dayKey} 的小记不同'),
          Text('本地：${conflict.localBodies.join('、')}'),
          Text('备份：${conflict.backupBodies.join('、')}'),
          Wrap(
            spacing: 8,
            children: [
              ChoiceChip(
                label: const Text('保留本地'),
                selected: choice == NoteChoice.keepLocal,
                onSelected: (_) => onChanged(NoteChoice.keepLocal),
              ),
              ChoiceChip(
                label: const Text('使用备份'),
                selected: choice == NoteChoice.useBackup,
                onSelected: (_) => onChanged(NoteChoice.useBackup),
              ),
              ChoiceChip(
                label: const Text('两份都保留'),
                selected: choice == NoteChoice.keepBoth,
                onSelected: (_) => onChanged(NoteChoice.keepBoth),
              ),
            ],
          ),
        ],
      ),
    );
  }
}

class _Heading extends StatelessWidget {
  const _Heading(this.text);

  final String text;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.fromLTRB(4, 12, 4, 8),
      child: Text(text, style: const TextStyle(fontSize: 13, color: Color(0xFF8E8E93))),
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
      child: Material(
        color: AppColors.of(context).card,
        borderRadius: BorderRadius.circular(20),
        child: child,
      ),
    );
  }
}
