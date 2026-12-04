import 'dart:convert';

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:habitdone/data/note_summary.dart';
import 'package:habitdone/features/home/home_controller.dart';
import 'package:habitdone/features/home/storage_auth_provider.dart';
import 'package:habitdone/features/home/storage_navigation.dart';
import 'package:habitdone/features/home/storage_privacy.dart';
import 'package:habitdone/features/detail/habit_detail_page.dart';
import 'package:habitdone/features/home/undo_dialog.dart';
import 'package:habitdone/features/common/app_notice.dart';
import 'package:habitdone/theme/app_theme.dart';
import 'package:material_ui/material_ui.dart';

final noteExclusionsProvider = StreamProvider(
  (ref) => ref.watch(habitRepositoryProvider).watchNoteExclusions(),
);
final noteSettingsProvider = StreamProvider.autoDispose.family(
  (ref, int id) => ref.watch(habitRepositoryProvider).watchNoteSettings(id),
);
final noteSummaryProvider = StreamProvider.autoDispose.family(
  (ref, NoteQuery query) =>
      ref.watch(habitRepositoryProvider).watchNoteSummary(query),
);
final noteHabitOptionsProvider = StreamProvider.autoDispose.family(
  (ref, NoteQuery query) =>
      ref.watch(habitRepositoryProvider).watchNoteHabits(query),
);
final summaryNoteProvider = StreamProvider.autoDispose.family(
  (ref, ({NoteQuery query, int id}) key) =>
      ref.watch(habitRepositoryProvider).watchSummaryNote(key.query, key.id),
);

({bool ready, bool failed, bool protect, String revision}) _policy(
  WidgetRef ref,
  int? scope,
) {
  final auth = ref.watch(storageAuthProvider);
  if (scope != null) {
    return (ready: true, failed: false, protect: auth.enabled, revision: '');
  }
  final excluded = ref.watch(noteExclusionsProvider),
      stored = ref.watch(homeStorageProvider);
  return (
    ready:
        auth.ready &&
        excluded.hasValue &&
        stored.hasValue &&
        !excluded.isLoading &&
        !stored.isLoading &&
        !excluded.hasError &&
        !stored.hasError,
    failed:
        (!auth.ready && auth.error != null) ||
        excluded.hasError ||
        stored.hasError,
    protect: auth.enabled,
    revision: jsonEncode([
      ([...?excluded.value]..sort()),
      stored.value,
    ]),
  );
}

Widget _privacyRetry(WidgetRef ref) => Center(
  child: TextButton(
    onPressed: () {
      ref.read(storageAuthProvider).load();
      ref.invalidate(noteExclusionsProvider);
      ref.invalidate(homeStorageProvider);
    },
    child: const Text('隐私设置读取失败，点击重试'),
  ),
);

MaterialPageRoute<void> habitNotesRoute(int habitId) =>
    MaterialPageRoute<void>(builder: (_) => NotesPage(habitId: habitId));
Future<void> openHabitNotes(BuildContext context, int habitId) =>
    Navigator.of(context).push<void>(habitNotesRoute(habitId));

class NotesPage extends ConsumerStatefulWidget {
  const NotesPage({this.habitId, super.key});
  final int? habitId;
  @override
  ConsumerState<NotesPage> createState() => _NotesPageState();
}

class _NotesPageState extends ConsumerState<NotesPage> {
  final _search = TextEditingController();
  int? _filter;
  int _limit = 50;
  bool _savingVisibility = false;
  @override
  void dispose() {
    _search.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) => ListenableBuilder(
    listenable: ref.watch(storageAuthProvider),
    builder: (context, _) => _build(context),
  );

  Widget _build(BuildContext context) {
    final scope = widget.habitId, policy = _policy(ref, widget.habitId);
    final optionsQuery = noteQuery(
      habitId: scope,
      protectStorage: policy.protect,
      visibilityRevision: policy.revision,
    );
    final optionsState = policy.ready && scope == null
        ? ref.watch(noteHabitOptionsProvider(optionsQuery))
        : null;
    final options =
        optionsState != null &&
            !optionsState.isLoading &&
            !optionsState.hasError
        ? optionsState.value ?? <NoteHabit>[]
        : <NoteHabit>[];
    final filter = options.any((h) => h.id == _filter) ? _filter : null;
    final query = noteQuery(
      habitId: scope,
      protectStorage: policy.protect,
      keyword: _search.text,
      filterHabitId: filter,
      limit: _limit + 1,
      visibilityRevision: policy.revision,
    );
    final notes = policy.ready ? ref.watch(noteSummaryProvider(query)) : null;
    final settings = scope == null
        ? null
        : ref.watch(noteSettingsProvider(scope));
    final config = settings?.value;
    return Scaffold(
      backgroundColor: AppColors.of(context).page,
      appBar: AppBar(title: Text(scope == null ? '小记汇总' : '习惯小记')),
      body: Column(
        children: [
          if (settings?.hasError ?? false)
            TextButton(
              onPressed: () => ref.invalidate(noteSettingsProvider(scope!)),
              child: const Text('显示设置读取失败，点击重试'),
            ),
          if (scope != null && config != null)
            SwitchListTile(
              title: const Text('在全局小记中显示'),
              subtitle: config.stored && policy.protect
                  ? const Text('已开启收纳区身份验证，暂不展示在全局小记中')
                  : null,
              value: config.visible,
              onChanged: _savingVisibility
                  ? null
                  : (value) async {
                      setState(() => _savingVisibility = true);
                      try {
                        await ref
                            .read(habitRepositoryProvider)
                            .setGlobalNotesVisible(scope, value);
                      } catch (_) {
                        if (context.mounted) {
                          showAppNotice(
                            context,
                            '没有保存显示设置',
                            kind: AppNoticeKind.error,
                          );
                        }
                      } finally {
                        if (mounted) setState(() => _savingVisibility = false);
                      }
                    },
            ),
          Padding(
            padding: const EdgeInsets.fromLTRB(16, 8, 16, 12),
            child: TextField(
              controller: _search,
              decoration: InputDecoration(
                hintText: '搜索小记',
                prefixIcon: const Icon(Icons.search),
                suffixIcon: _search.text.isEmpty
                    ? null
                    : IconButton(
                        tooltip: '清除搜索',
                        icon: const Icon(Icons.close),
                        onPressed: () {
                          _search.clear();
                          setState(() => _limit = 50);
                        },
                      ),
              ),
              onChanged: (_) => setState(() => _limit = 50),
            ),
          ),
          if (scope == null)
            Padding(
              padding: const EdgeInsets.fromLTRB(16, 0, 16, 8),
              child: (optionsState?.hasError ?? false)
                  ? TextButton(
                      onPressed: () => ref.invalidate(
                        noteHabitOptionsProvider(optionsQuery),
                      ),
                      child: const Text('习惯筛选读取失败，点击重试'),
                    )
                  : DropdownButton<int?>(
                      isExpanded: true,
                      value: filter,
                      hint: const Text('全部习惯'),
                      items: [
                        const DropdownMenuItem<int?>(
                          value: null,
                          child: Text('全部习惯'),
                        ),
                        for (final habit in options)
                          DropdownMenuItem<int?>(
                            value: habit.id,
                            child: Text(
                              '${habit.emoji} ${habit.name}',
                              maxLines: 1,
                              overflow: TextOverflow.ellipsis,
                            ),
                          ),
                      ],
                      onChanged: !policy.ready
                          ? null
                          : (value) => setState(() {
                              _filter = value;
                              _limit = 50;
                            }),
                    ),
            ),
          Expanded(
            child: policy.failed
                ? _privacyRetry(ref)
                : !policy.ready || notes == null || notes.isLoading
                ? const Center(child: CircularProgressIndicator())
                : notes.hasError
                ? Center(
                    child: TextButton(
                      onPressed: () =>
                          ref.invalidate(noteSummaryProvider(query)),
                      child: const Text('小记读取失败，点击重试'),
                    ),
                  )
                : _list(notes.value ?? [], scope, filter),
          ),
        ],
      ),
    );
  }

  Widget _list(List<SummaryNote> rows, int? scope, int? filter) {
    if (rows.isEmpty) {
      return Center(
        child: Text(
          _search.text.trim().isNotEmpty || filter != null
              ? '没有找到匹配的小记'
              : '还没有小记',
        ),
      );
    }
    final count = rows.length > _limit ? _limit : rows.length;
    return ListView.separated(
      padding: const EdgeInsets.fromLTRB(16, 0, 16, 28),
      itemCount: count + (rows.length > _limit ? 1 : 0),
      separatorBuilder: (_, _) => const Divider(height: 1),
      itemBuilder: (context, index) {
        if (index == count) {
          return TextButton(
            onPressed: () => setState(() => _limit += 50),
            child: const Text('加载更多'),
          );
        }
        final note = rows[index];
        return ListTile(
          contentPadding: const EdgeInsets.symmetric(vertical: 8),
          title: Text(note.body, maxLines: 3, overflow: TextOverflow.ellipsis),
          subtitle: Padding(
            padding: const EdgeInsets.only(top: 6),
            child: Text(
              '${note.dayKey} · ${note.emoji} ${note.name}${note.archived ? ' · 已归档' : ''}',
            ),
          ),
          trailing: const Icon(Icons.chevron_right),
          onTap: () => Navigator.of(context).push(
            MaterialPageRoute<void>(
              builder: (_) => NotePage(noteId: note.id, scopeHabitId: scope),
            ),
          ),
        );
      },
    );
  }
}

/// Rechecks live eligibility even while an editor is open. An ineligible global
/// note has no name/body in the rendered page, including its app bar.
class NotePage extends ConsumerStatefulWidget {
  const NotePage({required this.noteId, this.scopeHabitId, super.key});
  final int noteId;
  final int? scopeHabitId;
  bool get showsHabitLink => scopeHabitId == null;
  @override
  ConsumerState<NotePage> createState() => _NotePageState();
}

class _NotePageState extends ConsumerState<NotePage> {
  final _body = TextEditingController();
  bool _loaded = false, _editing = false, _busy = false;
  int? _habitId;
  @override
  void dispose() {
    _body.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) => ListenableBuilder(
    listenable: ref.watch(storageAuthProvider),
    builder: (context, _) {
      final policy = _policy(ref, widget.scopeHabitId);
      final query = noteQuery(
        habitId: widget.scopeHabitId,
        protectStorage: policy.protect,
        visibilityRevision: policy.revision,
      );
      final value = policy.ready
          ? ref.watch(summaryNoteProvider((query: query, id: widget.noteId)))
          : null;
      final note = value?.value;
      if (policy.failed) {
        return Scaffold(
          appBar: AppBar(title: const Text('小记')),
          body: _privacyRetry(ref),
        );
      }
      if (!policy.ready || value == null || value.isLoading) {
        return const Scaffold(body: Center(child: CircularProgressIndicator()));
      }
      if (value.hasError) {
        return Scaffold(
          appBar: AppBar(title: const Text('小记')),
          body: Center(
            child: TextButton(
              onPressed: () => ref.invalidate(
                summaryNoteProvider((query: query, id: widget.noteId)),
              ),
              child: const Text('小记读取失败，点击重试'),
            ),
          ),
        );
      }
      if (note == null) {
        return Scaffold(
          appBar: AppBar(title: const Text('小记')),
          body: const Center(child: Text('这条小记暂不可用')),
        );
      }
      if (!_loaded) {
        _body.text = note.body;
        _habitId = note.habitId;
        _loaded = true;
      }
      return Scaffold(
        backgroundColor: AppColors.of(context).page,
        appBar: AppBar(
          title: const Text('小记'),
          actions: [
            if (!_editing)
              IconButton(
                tooltip: '编辑',
                onPressed: _busy
                    ? null
                    : () => setState(() {
                        _body.text = note.body;
                        _editing = true;
                      }),
                icon: const Icon(Icons.edit_outlined),
              ),
            IconButton(
              tooltip: '删除',
              onPressed: _busy ? null : () => _delete(query),
              icon: const Icon(Icons.delete_outline),
            ),
          ],
        ),
        body: Padding(
          padding: const EdgeInsets.all(20),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Text(
                '${note.dayKey} · ${note.emoji} ${note.name}${note.archived ? ' · 已归档' : ''}',
                style: Theme.of(context).textTheme.labelLarge,
              ),
              const SizedBox(height: 16),
              Expanded(
                child: _editing
                    ? TextField(
                        controller: _body,
                        onChanged: (_) => setState(() {}),
                        expands: true,
                        maxLines: null,
                        minLines: null,
                        textAlignVertical: TextAlignVertical.top,
                        decoration: const InputDecoration(hintText: '小记'),
                      )
                    : SingleChildScrollView(
                        child: SelectableText(
                          note.body,
                          style: Theme.of(context).textTheme.bodyLarge,
                        ),
                      ),
              ),
              const SizedBox(height: 12),
              if (_editing)
                FilledButton(
                  onPressed: _busy || _body.text.trim().isEmpty
                      ? null
                      : () => _change(query, delete: false),
                  child: Text(_busy ? '保存中…' : '保存'),
                )
              else if (widget.showsHabitLink)
                OutlinedButton(
                  onPressed: _busy ? null : () => _openHabit(query),
                  child: const Text('查看习惯'),
                ),
            ],
          ),
        ),
      );
    },
  );

  Future<void> _delete(NoteQuery query) async {
    if (ref.read(storagePrivacyProvider).cover != StorageCover.none) return;
    final auth = ref.read(storageAuthProvider),
        epoch = ref.read(storageAuthProvider).epoch;
    final confirmed = await showUndoCheckInDialog(
      context,
      title: '删除小记',
      message: '只删除这条小记，打卡记录保留。',
      confirmText: '删除',
    );
    if (confirmed == true &&
        mounted &&
        auth.epoch == epoch &&
        auth.interactive) {
      await _change(query, delete: true);
    }
  }

  Future<void> _change(NoteQuery query, {required bool delete}) async {
    if (_busy || (!delete && _body.text.trim().isEmpty)) return;
    final privacy = ref.read(storagePrivacyProvider);
    final auth = ref.read(storageAuthProvider),
        epoch = ref.read(storageAuthProvider).epoch;
    bool allowed() =>
        auth.ready &&
        auth.interactive &&
        auth.epoch == epoch &&
        auth.enabled == query.protectStorage &&
        privacy.cover == StorageCover.none;
    setState(() => _busy = true);
    try {
      final ok = await ref
          .read(habitRepositoryProvider)
          .changeSummaryNote(
            query,
            widget.noteId,
            body: delete ? null : _body.text.trim(),
            stillAllowed: allowed,
          );
      if (!mounted || !allowed()) return;
      if (!ok) {
        showAppNotice(context, '这条小记暂不可用', kind: AppNoticeKind.error);
        return;
      }
      if (_habitId != null) ref.invalidate(habitNotesProvider(_habitId!));
      if (delete) {
        Navigator.of(context).pop();
      } else {
        setState(() => _editing = false);
      }
    } catch (_) {
      if (mounted) {
        showAppNotice(
          context,
          delete ? '没有删除小记' : '没有保存小记',
          kind: AppNoticeKind.error,
        );
      }
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  Future<void> _openHabit(NoteQuery query) async {
    final auth = ref.read(storageAuthProvider),
        epoch = ref.read(storageAuthProvider).epoch;
    final note = await ref
        .read(habitRepositoryProvider)
        .summaryNote(query, widget.noteId);
    if (!mounted ||
        note == null ||
        !auth.ready ||
        ref.read(storagePrivacyProvider).cover != StorageCover.none ||
        !auth.interactive ||
        auth.epoch != epoch ||
        auth.enabled != query.protectStorage) {
      return;
    }
    Future<void> open() => Navigator.of(context).push<void>(
      MaterialPageRoute<void>(
        builder: (_) => HabitDetailPage(habitId: note.habitId),
      ),
    );
    if (note.stored) {
      await ref.read(storageNavigationProvider).run<void>(auth, open);
    } else {
      await open();
    }
  }
}
