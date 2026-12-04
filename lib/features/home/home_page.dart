import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter/services.dart';
import 'package:habitdone/domain/home_order.dart';
import 'package:habitdone/data/storage_auth.dart';
import 'package:habitdone/domain/home_storage.dart';
import 'package:habitdone/domain/home_sections.dart';
import 'package:habitdone/features/home/storage_auth_provider.dart';
import 'package:habitdone/features/home/storage_auth_dialog.dart';
import 'package:habitdone/features/home/storage_navigation.dart';
import 'package:habitdone/features/home/storage_privacy.dart';
import 'package:habitdone/data/habit_repository.dart';
import 'package:habitdone/domain/app_ui.dart';
import 'package:habitdone/domain/check_in.dart';
import 'package:habitdone/domain/home_board.dart';
import 'package:habitdone/features/common/app_notice.dart';
import 'package:habitdone/features/common/habit_form_sheet.dart';
import 'package:habitdone/features/common/keyboard_lift.dart';
import 'package:habitdone/features/common/soft_chip.dart';
import 'package:habitdone/features/settings/settings_page.dart';
import 'package:habitdone/features/detail/habit_detail_page.dart';
import 'package:habitdone/features/home/done_button.dart';
import 'package:habitdone/features/home/flying_card.dart';
import 'package:habitdone/features/home/habit_heatmap.dart';
import 'package:habitdone/features/home/week_board.dart';
import 'package:habitdone/features/home/home_controller.dart';
import 'package:habitdone/features/home/undo_dialog.dart';
import 'package:habitdone/theme/app_theme.dart';
import 'package:habitdone/theme/motion.dart';
import 'package:material_ui/material_ui.dart';

const _palette = <int>[0xA76F54, 0xCA6182, 0x5B7C99, 0x6E8B74];

class HomePage extends ConsumerStatefulWidget {
  const HomePage({super.key});

  @override
  ConsumerState<HomePage> createState() => _HomePageState();
}

class _HomePageState extends ConsumerState<HomePage>
    with SingleTickerProviderStateMixin {
  final ScrollController _scroll = ScrollController();
  final Map<int, GlobalKey> _cardKeys = {};
  final Map<int, GlobalKey<DoneButtonState>> _doneKeys = {};
  final Map<int, OverlayPortalController> _portals = {};
  final Map<int, Offset> _flightFrom = {};
  final Map<int, HomeBucket> _hold = {};
  final Set<int> _entrancePlayed = {};
  bool _showEnded = false;
  bool _authDialogOpen = false;
  late StorageAuth _auth;
  int _lastAuthEpoch = 0;
  bool _wasStorageExpanded = false;
  final _reorderKey = GlobalKey<SliverReorderableListState>();

  @override
  void initState() {
    super.initState();
    _auth = ref.read(storageAuthProvider)..addListener(_authChanged);
    _lastAuthEpoch = _auth.epoch;
    _wasStorageExpanded = _auth.expanded;
  }

  void _authChanged() {
    if (!mounted) return;
    final revoked = (_wasStorageExpanded && !_auth.expanded) || _lastAuthEpoch != _auth.epoch;
    _wasStorageExpanded = _auth.expanded;
    _lastAuthEpoch = _auth.epoch;
    if (revoked || _auth.obscured) {
      _reorderKey.currentState?.cancelReorder();
      _dragging = false;
      _dropAllowed = false;
      _dragHabit = null;
      _dragTarget = null;
      _clearFlight();
      _hold.clear();
    }
    setState(() {});
  }

  String? _dragTarget;
  bool _dropAllowed = false;
  bool _dropHandled = false;
  HabitCardData? _dragHabit;
  final _storageHeaderKey = GlobalKey();
  final _viewportKey = GlobalKey();
  bool _moving = false;
  bool _dragging = false;
  bool _orderSaving = false;
  List<String>? _orderOverride;
  bool _uncategorizedOnly = false;
  int? _categoryFilter;
  late final AnimationController _move = AnimationController(
    vsync: this,
    duration: cardMoveDuration,
  );
  final Map<int, Offset> _flightTo = {};

  @override
  void dispose() {
    _auth.removeListener(_authChanged);
    _auth.lock(deferNotification: true);
    _scroll.dispose();
    _move.dispose();
    super.dispose();
  }

  GlobalKey _cardKey(int id) => _cardKeys.putIfAbsent(id, GlobalKey.new);

  OverlayPortalController _portal(int id) =>
      _portals.putIfAbsent(id, OverlayPortalController.new);

  GlobalKey<DoneButtonState> _doneKey(int id) =>
      _doneKeys.putIfAbsent(id, GlobalKey<DoneButtonState>.new);

  @override
  Widget build(BuildContext context) {
    final habits = ref.watch(homeHabitsProvider);
    final storage = ref.watch(homeStorageProvider).value ?? const <String>[];
    final storageIds = storage.toSet();
    final auth = ref.watch(storageAuthProvider);

    final categories = ref.watch(categoriesProvider);
    final weekStart = ref.watch(weekStartProvider).value ?? DateTime.monday;
    return Scaffold(
      resizeToAvoidBottomInset: false,
      body: SafeArea(
        child: habits.when(
          data: (items) {
            final order =
                _orderOverride ??
                ref.watch(homeOrderProvider).value ??
                const <String>[];
            final sorted = orderHomeHabits(items, order, (habit) => habit.uuid);
            final active = sorted
                .where(
                  (habit) => !habit.archived && !storageIds.contains(habit.uuid),
                )
                .toList();
            final visible = active.where((habit) {
              if (_uncategorizedOnly) {
                return habit.categoryId == null;
              }
              if (_categoryFilter == null) {
                return true;
              }
              return habit.categoryId == _categoryFilter;
            }).toList();
            final storageState = ref.watch(homeStorageProvider);
            if (storageState.hasError) {
              return const Center(child: Text('无法读取收纳位置'));
            }
            if (!storageState.hasValue) {
              return const Center(child: CircularProgressIndicator());
            }
            final ui = ref.watch(appUiProvider).value ?? AppUi.fallback;
            return _HomeBody(
              habits: visible,
              stored: orderHomeHabits(
                sorted
                    .where(
                      (h) =>
                          !h.archived &&
                          h.uuid != null &&
                          storageIds.contains(h.uuid),
                    )
                    .toList(),
                storage,
                (h) => h.uuid,
              ),
              storageAuth: auth,
              reorderKey: _reorderKey,
              storageHeaderKey: _storageHeaderKey,
              viewportKey: _viewportKey,
              dropAllowed: () => _dropAllowed && !_dropHandled,
              onDragStarted: (habit) { _dragHabit = habit; _dropHandled = false; },
              onDragReleased: () {
                final habit = _dragHabit;
                if (_dropAllowed && _dragTarget == 'storage' && habit != null && !storageIds.contains(habit.uuid)) {
                  _dropHandled = true;
                  _moveStorage(habit, true);
                }
              },
              onDropAllowed: (allowed) => _dropAllowed = allowed,
              onStorageHeader: _storageHeader,
              onMoveStorage: _moveStorage,
              dragTarget: _dragTarget,
              onDragTarget: (target) {
                if (!_dragging) return;
                if (mounted && _dragTarget != target) {
                  setState(() => _dragTarget = target);
                }
              },
              showOverview: ui.showHomeOverview,
              emptyGuide: sorted.every((h) => h.archived)
                  ? (items.isEmpty
                        ? EmptyHomeKind.first
                        : EmptyHomeKind.archivedOnly)
                  : null,
              weekStart: weekStart,
              scroll: _scroll,
              showEnded: _showEnded,
              flying: _flightFrom.isNotEmpty,
              flightFrom: _flightFrom,
              flightTo: _flightTo,
              progress: _move,
              hold: _hold,
              cardKey: _cardKey,
              doneKey: _doneKey,
              portal: _portal,
              entrancePlayed: _entrancePlayed,
              onEntranceStarted: (id) => _entrancePlayed.add(id),
              onToggleEnded: () => setState(() => _showEnded = !_showEnded),
              onCheckIn: _checkIn,
              onOpen: (habit) {
                if (!_dragging && !_orderSaving) _open(habit);
              },
              reorderEnabled: !_moving && !_orderSaving,
              onReorder: _reorderHabits,
              onDragChanged: (dragging) {
                if (!mounted) return;
                setState(() {
                  _dragging = dragging;
                  if (dragging) {
                    _dropAllowed = false;
                  } else {
                    _dragTarget = null;
                    _dragHabit = null;
                  }
                });
                if (dragging) HapticFeedback.selectionClick();
              },
              onAdd: _addHabit,
              onSettings: _settings,
              onFilter: () => _openFilter([...?categories.value]),
            );
          },
          loading: () => const Center(child: CircularProgressIndicator()),
          error: (error, _) => Center(child: Text('$error')),
        ),
      ),
    );
  }

  Future<void> _reorderHabits(
    List<HabitCardData> section,
    int from,
    int to,
    bool storage,
  ) async {
    if (_moving || _orderSaving || from == to) return;
    final stored = ref.read(homeStorageProvider).value ?? const <String>[];
    if (storage && !ref.read(storageAuthProvider).expanded) return;
    final items = ref.read(homeHabitsProvider).requireValue;
    final sorted = orderHomeHabits(
      items,
      ref.read(homeOrderProvider).value ?? const [],
      (h) => h.uuid,
    );
    final all = storage
        ? stored
        : sorted.map((h) => h.uuid).whereType<String>().toList();
    final visible = section.map((h) => h.uuid).whereType<String>().toList();
    final next = reorderHomeSubset(all, visible, from, to);
    setState(() {
      if (!storage) _orderOverride = next;
      _orderSaving = true;
    });
    try {
      if (storage) {
        await ref.read(habitRepositoryProvider).setHomeStorageOrder(next);
      } else {
        await ref.read(homeOrderProvider.notifier).save(next);
      }
    } catch (_) {
      if (mounted) {
        showAppNotice(context, '排序未保存，已恢复原顺序', kind: AppNoticeKind.error);
      }
    } finally {
      if (mounted) {
        setState(() {
          _orderOverride = null;
          _orderSaving = false;
        });
      }
    }
  }

  Future<void> _moveStorage(HabitCardData habit, bool stored) async {
    final uuid = habit.uuid;
    if (uuid == null || _orderSaving) return;
    if (!stored && !ref.read(storageAuthProvider).expanded) return;
    setState(() => _orderSaving = true);
    try {
      await ref
          .read(habitRepositoryProvider)
          .moveHomeStorage(uuid, stored: stored);
    } catch (_) {
      if (mounted) {
        showAppNotice(context, '收纳位置未保存，已恢复原位置', kind: AppNoticeKind.error);
      }
    } finally {
      if (mounted) setState(() => _orderSaving = false);
    }
  }

  Future<void> _storageHeader() async {
    final auth = ref.read(storageAuthProvider);
    if (!auth.ready) {
      showAppNotice(
        context,
        auth.error ?? '保护配置读取中',
        kind: AppNoticeKind.error,
      );
      return;
    }
    if (auth.busy || _authDialogOpen || _dragging) return;
    if (auth.expanded) {
      auth.collapse();
      return;
    }
    if (!auth.enabled) {
      auth.openUnprotected();
      return;
    }
    _authDialogOpen = true;
    try {
      final privacy = ref.read(storagePrivacyProvider);
      await privacy.expandHome(
        () => mounted
            ? showStorageAuthentication(context, auth, expand: true, fresh: false)
            : Future.value(false),
      );
      if (mounted && privacy.expansionFailed) {
        showAppNotice(context, '无法启用隐私保护，请重试', kind: AppNoticeKind.error);
      }
    } finally {
      _authDialogOpen = false;
    }
  }

  Future<void> _checkIn(HabitCardData habit) async {
    final storage = ref.read(homeStorageProvider).value ?? const <String>[];
    if (storage.contains(habit.uuid) && !ref.read(storageAuthProvider).expanded) {
      return;
    }
    if (_moving || _dragging || _orderSaving) {
      return;
    }
    final session = ref.read(storageAuthProvider);
    final storageSession = storage.contains(habit.uuid) && session.enabled;
    final sessionEpoch = session.epoch;
    final bucket = homeBucket(
      today: DateTime.now(),
      endDay: habit.endDay,
      todayCount: habit.todayCount,
      target: habit.target,
    );
    if (bucket == HomeBucket.ended) {
      return;
    }
    _moving = true;
    try {
      if (bucket == HomeBucket.doneToday) {
        final confirmUndo = ref.read(appUiProvider).value?.confirmUndo ?? true;
        if (confirmUndo) {
          Future<bool?> confirm() => showUndoCheckInDialog(context, title: '撤销一次', message: '只撤销最近的一次，笔记会保留。');
          final undo = storageSession ? await ref.read(storageNavigationProvider).run<bool>(session, confirm) : await confirm();
          if (undo != true || !mounted) {
            return;
          }
        }
        if (storageSession && (!session.expanded || session.epoch != sessionEpoch)) return;
        if (!dropsBelowTarget(count: habit.todayCount, target: habit.target)) {
          final outcome = await ref
              .read(homeHabitsProvider.notifier)
              .decrementOn(habit.id, DateTime.now());
          if (outcome == null && mounted) {
            _showFailure();
          }
          return;
        }
        await _animateThenMove(
          habit: habit,
          hold: HomeBucket.doneToday,
          reverse: true,
          write: () => ref
              .read(homeHabitsProvider.notifier)
              .decrementOn(habit.id, DateTime.now()),
        );
        return;
      }
      final willFinish = habit.todayCount + 1 >= habit.target;
      if (!willFinish) {
        final outcome = await ref
            .read(homeHabitsProvider.notifier)
            .checkIn(habit.id);
        if (!mounted) {
          return;
        }
        if (outcome == null) {
          _showFailure();
        } else {
          await _doneKey(habit.id).currentState?.pulse();
        }
        return;
      }
      await _animateThenMove(
        habit: habit,
        hold: HomeBucket.open,
        reverse: false,
        write: () => ref.read(homeHabitsProvider.notifier).checkIn(habit.id),
      );
    } finally {
      _moving = false;
    }
  }

  /// The button animation finishes while the card is held in its current
  /// section. The overlay move starts only after that future completes.
  Future<void> _animateThenMove({
    required HabitCardData habit,
    required HomeBucket hold,
    required bool reverse,
    required Future<CheckInOutcome?> Function() write,
  }) async {
    setState(() => _hold[habit.id] = hold);
    await WidgetsBinding.instance.endOfFrame;
    if (!mounted) {
      return;
    }
    if ((ref.read(homeStorageProvider).value ?? const <String>[]).contains(habit.uuid) && !ref.read(storageAuthProvider).expanded) {
      setState(() => _hold.remove(habit.id));
      return;
    }
    final button = _doneKey(habit.id).currentState;
    final animate = ref.read(appUiProvider).value?.yearAnimation ?? true;
    final motion = !animate
        ? Future<void>.value()
        : reverse
        ? (button?.playReverse() ?? Future<void>.value())
        : (button?.playComplete() ?? Future<void>.value());
    CheckInOutcome? outcome;
    try {
      outcome = await write();
    } catch (_) {
      outcome = null;
    }
    final finished = outcome != null && (reverse || outcome.justCompleted);
    if (!finished) {
      button?.snapToDone(hold == HomeBucket.doneToday);
      if (mounted) {
        setState(() => _hold.remove(habit.id));
        _showFailure();
      }
      return;
    }
    try {
      await motion;
    } catch (_) {
      // The row is already stored. Leaving the page only drops the motion.
    }
    if (!mounted) {
      return;
    }
    await _moveFromHold(habit.id);
  }

  Future<void> _moveFromHold(int id) async {
    final before = _capture();
    if (before.isEmpty || !mounted) {
      setState(() => _hold.remove(id));
      return;
    }
    setState(() {
      _flightFrom
        ..clear()
        ..addAll(before);
      _flightTo.clear();
    });
    for (final cardId in before.keys) {
      if (cardId != id) {
        _portal(cardId).show();
      }
    }
    _portal(id).show();
    _move.value = 0;
    setState(() => _hold.remove(id));
    await WidgetsBinding.instance.endOfFrame;
    if (!mounted) {
      return;
    }
    final after = _capture();
    final moved = after.entries.any((entry) {
      final origin = _flightFrom[entry.key];
      return origin != null && (origin - entry.value).distance >= 1;
    });
    if (!moved) {
      _clearFlight();
      return;
    }
    setState(() {
      _flightTo
        ..clear()
        ..addAll(after);
    });
    await WidgetsBinding.instance.endOfFrame;
    if (!mounted) {
      return;
    }
    try {
      await _move.forward(from: 0);
    } catch (_) {
      // The write has already finished.
    } finally {
      _clearFlight();
    }
  }

  void _clearFlight() {
    if (!mounted) {
      return;
    }
    for (final portal in _portals.values) {
      if (portal.isShowing) {
        portal.hide();
      }
    }
    setState(() {
      _flightFrom.clear();
      _flightTo.clear();
    });
  }

  void _showFailure() {
    showAppNotice(context, '没有写入打卡记录', kind: AppNoticeKind.error);
  }

  Map<int, Offset> _capture() {
    final overlay = Overlay.of(context).context.findRenderObject();
    if (overlay == null) {
      return const {};
    }
    final offsets = <int, Offset>{};
    for (final entry in _cardKeys.entries) {
      final box = entry.value.currentContext?.findRenderObject() as RenderBox?;
      if (box == null || !box.attached || !box.hasSize) {
        continue;
      }
      final translation = box.getTransformTo(overlay).getTranslation();
      offsets[entry.key] = Offset(translation.x, translation.y);
    }
    return offsets;
  }

  Future<void> _open(HabitCardData habit) {
    if ((ref.read(homeStorageProvider).value ?? const <String>[]).contains(
          habit.uuid,
        ) &&
        !ref.read(storageAuthProvider).expanded) {
      return Future.value();
    }
    final stored = (ref.read(homeStorageProvider).value ?? const <String>[]).contains(habit.uuid);
    Future<void> open() => Navigator.of(context).push(
      PageRouteBuilder<void>(
        transitionDuration: routeDuration,
        reverseTransitionDuration: routeDuration,
        pageBuilder: (context, _, _) => HabitDetailPage(habitId: habit.id),
        transitionsBuilder: (context, animation, _, child) {
          final curved = CurvedAnimation(parent: animation, curve: motionCurve);
          return FadeTransition(
            opacity: curved,
            child: SlideTransition(
              position: Tween<Offset>(
                begin: const Offset(0.08, 0),
                end: Offset.zero,
              ).animate(curved),
              child: child,
            ),
          );
        },
      ),
    );

    return stored ? ref.read(storageNavigationProvider).run<void>(_auth, open) : open();
  }

  Future<void> _addHabit() async {
    final current = ref.read(homeHabitsProvider).value?.length ?? 0;
    final draft = await showHabitForm(
      context,
      suggestedColor: _palette[current % _palette.length],
    );
    if (draft == null || !mounted) {
      return;
    }
    await ref
        .read(homeHabitsProvider.notifier)
        .addHabit(
          name: draft.name,
          description: draft.description,
          emoji: draft.emoji,
          color: draft.color,
          dailyTarget: draft.dailyTarget,
          periodKind: draft.periodKind,
          periodTarget: draft.periodTarget,
          categoryId: draft.categoryId,
          startDay: draft.startDay,
          endDay: draft.endDay,
        );
    if (mounted) {
      showAppNotice(context, '已保存', kind: AppNoticeKind.success);
    }
  }

  void _settings() {
    Navigator.of(
      context,
    ).push(MaterialPageRoute<void>(builder: (context) => const SettingsPage()));
  }

  Future<void> _openFilter(List<HabitCategory> categories) async {
    await showModalBottomSheet<void>(
      context: context,
      isScrollControlled: true,
      backgroundColor: AppColors.of(context).card,
      builder: (context) {
        return Padding(
          padding: const EdgeInsets.fromLTRB(20, 20, 20, 28),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              const Text(
                '分类',
                style: TextStyle(fontSize: 18, fontWeight: FontWeight.w700),
              ),
              const SizedBox(height: 12),
              Wrap(
                spacing: 8,
                runSpacing: 8,
                children: [
                  SoftChip(
                    label: '全部',
                    selected: !_uncategorizedOnly && _categoryFilter == null,
                    onSelected: (_) {
                      setState(() {
                        _uncategorizedOnly = false;
                        _categoryFilter = null;
                      });
                      Navigator.of(context).pop();
                    },
                  ),
                  SoftChip(
                    label: '未分类',
                    selected: _uncategorizedOnly,
                    onSelected: (_) {
                      setState(() {
                        _uncategorizedOnly = true;
                        _categoryFilter = null;
                      });
                      Navigator.of(context).pop();
                    },
                  ),
                  for (final category in categories)
                    SoftChip(
                      label: category.name,
                      selected: _categoryFilter == category.id,
                      onSelected: (_) {
                        setState(() {
                          _uncategorizedOnly = false;
                          _categoryFilter = category.id;
                        });
                        Navigator.of(context).pop();
                      },
                    ),
                ],
              ),
              Align(
                alignment: Alignment.centerRight,
                child: TextButton(
                  onPressed: () {
                    Navigator.of(context).pop();
                    _manageCategories(categories);
                  },
                  child: const Text('管理分类'),
                ),
              ),
            ],
          ),
        );
      },
    );
  }

  Future<void> _manageCategories(List<HabitCategory> categories) async {
    final name = TextEditingController();
    await showModalBottomSheet<void>(
      context: context,
      isScrollControlled: true,
      backgroundColor: AppColors.of(context).card,
      builder: (sheetContext) {
        return StatefulBuilder(
          builder: (context, setSheet) {
            Future<void> reload() async {
              ref.invalidate(categoriesProvider);
              final rows = await ref.read(habitRepositoryProvider).categories();
              setSheet(
                () => categories
                  ..clear()
                  ..addAll(rows),
              );
            }

            return KeyboardLift(
              child: Padding(
                padding: const EdgeInsets.fromLTRB(20, 16, 20, 16),
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    const Text(
                      '管理分类',
                      style: TextStyle(
                        fontSize: 18,
                        fontWeight: FontWeight.w700,
                      ),
                    ),
                    for (var index = 0; index < categories.length; index++)
                      ListTile(
                        contentPadding: EdgeInsets.zero,
                        title: Text(categories[index].name),
                        trailing: Row(
                          mainAxisSize: MainAxisSize.min,
                          children: [
                            IconButton(
                              onPressed: index == 0
                                  ? null
                                  : () async {
                                      await ref
                                          .read(habitRepositoryProvider)
                                          .moveCategory(
                                            categories[index].id,
                                            up: true,
                                          );
                                      await reload();
                                    },
                              icon: const Icon(Icons.arrow_upward),
                            ),
                            IconButton(
                              onPressed: () async {
                                final next = await _renameCategory(
                                  categories[index].name,
                                );
                                if (next == null || next.trim().isEmpty) {
                                  return;
                                }
                                await ref
                                    .read(habitRepositoryProvider)
                                    .renameCategory(
                                      categories[index].id,
                                      next.trim(),
                                    );
                                await reload();
                              },
                              icon: const Icon(Icons.edit_outlined),
                            ),
                            IconButton(
                              onPressed: () async {
                                final confirmed = await showUndoCheckInDialog(
                                  context,
                                  title: '删除分类',
                                  message: '分类会被删除。里面的习惯改为未分类，打卡记录保留。',
                                  confirmText: '删除',
                                );
                                if (confirmed != true) {
                                  return;
                                }
                                await ref
                                    .read(habitRepositoryProvider)
                                    .deleteCategory(categories[index].id);
                                ref.invalidate(homeHabitsProvider);
                                await reload();
                              },
                              icon: const Icon(Icons.delete_outline),
                            ),
                          ],
                        ),
                      ),
                    Row(
                      children: [
                        Expanded(
                          child: TextField(
                            controller: name,
                            decoration: const InputDecoration(hintText: '新分类'),
                          ),
                        ),
                        TextButton(
                          onPressed: () async {
                            if (name.text.trim().isEmpty) {
                              return;
                            }
                            await ref
                                .read(habitRepositoryProvider)
                                .addCategory(name.text);
                            name.clear();
                            await reload();
                          },
                          child: const Text('添加'),
                        ),
                      ],
                    ),
                  ],
                ),
              ),
            );
          },
        );
      },
    );
    name.dispose();
  }

  Future<String?> _renameCategory(String current) {
    final controller = TextEditingController(text: current);
    return showDialog<String>(
      context: context,
      builder: (context) {
        return AlertDialog(
          title: const Text('修改分类'),
          content: TextField(controller: controller, autofocus: true),
          actions: [
            TextButton(
              onPressed: () => Navigator.of(context).pop(),
              child: const Text('取消'),
            ),
            TextButton(
              onPressed: () => Navigator.of(context).pop(controller.text),
              child: const Text('保存'),
            ),
          ],
        );
      },
    );
  }
}

class _HomeBody extends StatelessWidget {
  const _HomeBody({
    required this.habits,
    required this.stored,
    required this.storageAuth,
    required this.reorderKey,
    required this.storageHeaderKey,
    required this.viewportKey,
    required this.dropAllowed,
    required this.onDropAllowed,
    required this.onDragStarted,
    required this.onDragReleased,
    required this.onStorageHeader,
    required this.onMoveStorage,
    required this.dragTarget,
    required this.onDragTarget,
    required this.weekStart,
    required this.scroll,
    required this.showEnded,
    required this.flying,
    required this.flightFrom,
    required this.flightTo,
    required this.progress,
    required this.hold,
    required this.cardKey,
    required this.doneKey,
    required this.portal,
    required this.entrancePlayed,
    required this.onEntranceStarted,
    required this.onToggleEnded,
    required this.onCheckIn,
    required this.onOpen,
    required this.onAdd,
    required this.onSettings,
    required this.onFilter,
    required this.reorderEnabled,
    required this.onReorder,
    required this.onDragChanged,
    this.emptyGuide,
    this.showOverview = false,
  });

  final List<HabitCardData> habits, stored;
  final StorageAuth storageAuth;
  final GlobalKey<SliverReorderableListState> reorderKey;
  final GlobalKey storageHeaderKey, viewportKey;
  final bool Function() dropAllowed;
  final ValueChanged<bool> onDropAllowed;
  final ValueChanged<HabitCardData> onDragStarted;
  final VoidCallback onDragReleased;
  final VoidCallback onStorageHeader;
  final void Function(HabitCardData, bool) onMoveStorage;
  final String? dragTarget;
  final ValueChanged<String?> onDragTarget;
  final int weekStart;
  final ScrollController scroll;
  final bool showEnded;
  final bool flying;
  final Map<int, Offset> flightFrom;
  final Map<int, Offset> flightTo;
  final Animation<double> progress;
  final Map<int, HomeBucket> hold;
  final GlobalKey Function(int id) cardKey;
  final GlobalKey<DoneButtonState> Function(int id) doneKey;
  final OverlayPortalController Function(int id) portal;
  final Set<int> entrancePlayed;
  final ValueChanged<int> onEntranceStarted;
  final VoidCallback onToggleEnded;
  final ValueChanged<HabitCardData> onCheckIn;
  final ValueChanged<HabitCardData> onOpen;
  final VoidCallback onAdd;
  final VoidCallback onSettings;
  final VoidCallback onFilter;
  final bool reorderEnabled;
  final void Function(List<HabitCardData>, int, int, bool) onReorder;
  final ValueChanged<bool> onDragChanged;
  final EmptyHomeKind? emptyGuide;
  final bool showOverview;

  @override
  Widget build(BuildContext context) {
    final today = DateTime.now();
    final sections = HomeSections<HabitCardData>(
      habits,
      (habit) => hold[habit.id] ?? homeBucket(
        today: today,
        endDay: habit.endDay,
        todayCount: habit.todayCount,
        target: habit.target,
      ),
    );
    final open = sections.items(HomeBucket.open);
    final done = sections.items(HomeBucket.doneToday);
    final ended = sections.items(HomeBucket.ended);
    final rows =
        <({HomeSlot slot, HabitCardData? habit, String? label, int? count})>[];
    void heading(String? label, int? count, bool stored, HomeBucket bucket) {
      rows.add((
        slot: HomeSlot(stored: stored, bucket: bucket),
        habit: null,
        label: label,
        count: count,
      ));
    }

    void cards(List<HabitCardData> items, bool stored, HomeBucket bucket) {
      for (final habit in items) {
        rows.add((
          slot: HomeSlot(uuid: habit.uuid, stored: stored, bucket: bucket),
          habit: habit,
          label: null,
          count: null,
        ));
      }
    }

    // Zero-height drop anchor preserves dragging out into an empty ordinary area.
    heading(null, null, false, HomeBucket.open);
    cards(open, false, HomeBucket.open);
    final doneTitle = sections.title(HomeBucket.doneToday);
    if (doneTitle != null) {
      heading(doneTitle, done.length, false, HomeBucket.doneToday);
      cards(done, false, HomeBucket.doneToday);
    }
    if (ended.isNotEmpty) heading('已结束', ended.length, false, HomeBucket.ended);
    if (showEnded) cards(ended, false, HomeBucket.ended);
    heading('收纳区', null, true, HomeBucket.open);
    if (storageAuth.ready && storageAuth.expanded) {
      for (final bucket in HomeBucket.values) {
        cards(
          stored
              .where(
                (h) =>
                    (hold[h.id] ??
                        homeBucket(
                          today: today,
                          endDay: h.endDay,
                          todayCount: h.todayCount,
                          target: h.target,
                        )) ==
                    bucket,
              )
              .toList(),
          true,
          bucket,
        );
      }
    }
    final epoch = storageAuth.epoch;
    return Listener(
      key: viewportKey,
      onPointerMove: (event) {
        final box =
            storageHeaderKey.currentContext?.findRenderObject() as RenderBox?;
        final hit =
            box != null &&
            box.attached &&
            (box.localToGlobal(Offset.zero) & box.size)
                .inflate(20)
                .contains(event.position);
        onDragTarget(hit ? 'storage' : null);
      },
      onPointerUp: (event) {
        final header = storageHeaderKey.currentContext?.findRenderObject() as RenderBox?;
        onDragTarget(header != null && header.attached && (header.localToGlobal(Offset.zero) & header.size).inflate(20).contains(event.position) ? 'storage' : null);
        final box =
            viewportKey.currentContext?.findRenderObject() as RenderBox?;
        onDropAllowed(
          box != null &&
              (box.localToGlobal(Offset.zero) & box.size).contains(
                event.position,
              ),
        );
      },
      onPointerCancel: (_) {
        onDropAllowed(false);
        reorderKey.currentState?.cancelReorder();
        onDragChanged(false);
      },
      child: CustomScrollView(
        controller: scroll,
        physics: flying ? const NeverScrollableScrollPhysics() : null,
        slivers: [
          SliverPadding(
            padding: const EdgeInsets.fromLTRB(16, 8, 16, 16),
            sliver: SliverToBoxAdapter(
              child: Column(
                children: [
                  _Header(
                    onAdd: onAdd,
                    onSettings: onSettings,
                    onFilter: onFilter,
                  ),
                  if (showOverview)
                    Padding(
                      padding: const EdgeInsets.only(top: 8),
                      child: Text(
                        '今天 ${done.length}/${open.length + done.length}',
                        style: TextStyle(
                          fontSize: 13,
                          color: AppColors.of(context).muted,
                        ),
                      ),
                    ),
                  if (emptyGuide != null)
                    Padding(
                      padding: const EdgeInsets.symmetric(vertical: 40),
                      child: Column(
                        children: [
                          Text(
                            emptyGuide == EmptyHomeKind.first
                                ? '创建第一个习惯'
                                : '进行中的习惯是空的',
                            style: const TextStyle(
                              fontSize: 18,
                              fontWeight: FontWeight.w600,
                            ),
                          ),
                          const SizedBox(height: 14),
                          FilledButton(
                            onPressed: onAdd,
                            child: const Text('创建习惯'),
                          ),
                        ],
                      ),
                    ),
                ],
              ),
            ),
          ),
          SliverPadding(
            padding: const EdgeInsets.symmetric(horizontal: 16),
            sliver: SliverReorderableList(
              key: reorderKey,
              itemCount: rows.length,
              onReorderStart: (index) { onDragStarted(rows[index].habit!); onDragChanged(true); },
              onReorderEnd: (_) {
                onDragReleased();
                onDragTarget(null);
                onDragChanged(false);
              },
              onReorderItem: (from, to) {
                if (!dropAllowed() || epoch != storageAuth.epoch) return;
                final drop = planHomeDrop(
                  rows.map((r) => r.slot).toList(),
                  from,
                  to,
                  storageOpen: storageAuth.expanded,
                );
                if (drop == null) return;
                final habit = rows[from].habit!;
                if (drop.transfer) {
                  onMoveStorage(habit, drop.stored);
                  return;
                }
                final byUuid = {
                  for (final r in rows)
                    if (r.habit != null) r.habit!.uuid: r.habit!,
                };
                onReorder(
                  [for (final id in drop.section) byUuid[id]!],
                  drop.from,
                  drop.to,
                  drop.stored,
                );
              },
              proxyDecorator: (child, index, animation) => AnimatedBuilder(
                animation: animation,
                child: child,
                builder: (context, child) => Transform.scale(
                  scale: 1 + HomeReorderMotion.liftScale * animation.value,
                  child: child,
                ),
              ),
              itemBuilder: (context, index) {
                final row = rows[index];
                if (row.habit != null) {
                  return Padding(
                    key: ValueKey(row.habit!.id),
                    padding: const EdgeInsets.only(bottom: 14),
                    child: _placed(row.habit!, today, dragIndex: index),
                  );
                }
                if (row.label == null) {
                  return const SizedBox.shrink(
                    key: ValueKey('ordinary-drop-anchor'),
                  );
                }
                final storage = row.slot.stored;
                return Padding(
                  key: ValueKey('section-${row.label}'),
                  padding: const EdgeInsets.only(bottom: 12),
                  child: AnimatedContainer(
                    key: storage ? storageHeaderKey : null,
                    duration: routeDuration,
                    curve: motionCurve,
                    constraints: storage
                        ? const BoxConstraints(minHeight: 48)
                        : null,
                    padding: storage
                        ? const EdgeInsets.symmetric(vertical: 6)
                        : null,
                    decoration: BoxDecoration(
                      borderRadius: BorderRadius.circular(20),
                      color: storage && dragTarget == 'storage'
                          ? AppColors.of(context).chipFill
                          : Colors.transparent,
                    ),
                    child: _SectionPill(
                      label: row.label!,
                      count: row.count,
                      onTap: storage
                          ? onStorageHeader
                          : row.slot.bucket == HomeBucket.ended
                          ? onToggleEnded
                          : null,
                    ),
                  ),
                );
              },
            ),
          ),
          const SliverToBoxAdapter(child: SizedBox(height: 48)),
        ],
      ),
    );
  }

  Widget _placed(HabitCardData habit, DateTime today, {int? dragIndex}) {
    final card = _HabitCard(
      habit: habit,
      today: today,
      weekStart: weekStart,
      doneKey: doneKey(habit.id),
      playEntrance: !entrancePlayed.contains(habit.id),
      onEntranceStarted: () => onEntranceStarted(habit.id),
      onPressed: () => onCheckIn(habit),
      onOpen: () => onOpen(habit),
      dragIndex: reorderEnabled && habit.uuid != null ? dragIndex : null,
    );
    return KeyedSubtree(
      key: cardKey(habit.id),
      child: FlyingCard(
        portal: portal(habit.id),
        flying: flightFrom.containsKey(habit.id),
        from: flightFrom[habit.id],
        to: flightTo[habit.id],
        progress: progress,
        flightChild: _HabitCard(
          habit: habit,
          today: today,
          weekStart: weekStart,
          playEntrance: false,
          onPressed: () {},
          onOpen: () {},
        ),
        child: card,
      ),
    );
  }
}

enum EmptyHomeKind { first, archivedOnly }

class _Header extends StatelessWidget {
  const _Header({required this.onAdd, required this.onSettings, required this.onFilter});

  final VoidCallback onAdd;
  final VoidCallback onSettings;
  final VoidCallback onFilter;

  @override
  Widget build(BuildContext context) {
    return Row(
      children: [
        Expanded(
          child: _FittingTitle(
            text: appDisplayName(Localizations.localeOf(context)),
            style: TextStyle(fontSize: 30, fontWeight: FontWeight.w700, color: AppColors.of(context).ink),
          ),
        ),
        _HeaderButton(icon: Icons.add, onPressed: onAdd),
        const SizedBox(width: 8),
        _HeaderButton(icon: Icons.settings_outlined, onPressed: onSettings),
        const SizedBox(width: 8),
        _HeaderButton(icon: Icons.filter_alt_outlined, onPressed: onFilter),
      ],
    );
  }
}

class _FittingTitle extends StatelessWidget {
  const _FittingTitle({required this.text, required this.style});

  final String text;
  final TextStyle style;

  static const double _minFontSize = 22;

  @override
  Widget build(BuildContext context) {
    return LayoutBuilder(
      builder: (context, constraints) {
        final base = style.fontSize ?? 30;
        final maxWidth = constraints.maxWidth;
        var size = base;
        if (maxWidth.isFinite && maxWidth > 0) {
          final painter = TextPainter(
            text: TextSpan(text: text, style: style),
            maxLines: 1,
            textDirection: Directionality.of(context),
            textScaler: MediaQuery.textScalerOf(context),
          )..layout();
          if (painter.width > maxWidth) {
            size = (base * maxWidth / painter.width).clamp(_minFontSize, base);
          }
        }
        return Text(
          text,
          maxLines: 1,
          overflow: TextOverflow.ellipsis,
          style: style.copyWith(fontSize: size),
        );
      },
    );
  }
}

class _HeaderButton extends StatefulWidget {
  const _HeaderButton({required this.icon, required this.onPressed});

  final IconData icon;
  final VoidCallback onPressed;

  @override
  State<_HeaderButton> createState() => _HeaderButtonState();
}

class _HeaderButtonState extends State<_HeaderButton> {
  bool _down = false;

  @override
  Widget build(BuildContext context) {
    return GestureDetector(
      onTapDown: (_) => setState(() => _down = true),
      onTapCancel: () => setState(() => _down = false),
      onTapUp: (_) => setState(() => _down = false),
      onTap: widget.onPressed,
      child: AnimatedScale(
        scale: _down ? 0.92 : 1,
        duration: const Duration(milliseconds: 90),
        curve: motionCurve,
        child: Material(
          color: AppColors.of(context).chipFill,
          borderRadius: BorderRadius.circular(16),
          child: SizedBox(
            width: 42,
            height: 42,
            child: Icon(widget.icon, size: 20, color: AppColors.of(context).ink),
          ),
        ),
      ),
    );
  }
}

class _SectionPill extends StatelessWidget {
  const _SectionPill({required this.label, this.count, this.onTap});

  final String label;
  final int? count;
  final VoidCallback? onTap;

  @override
  Widget build(BuildContext context) {
    return Center(
      child: Material(
        color: AppColors.of(context).chipFill,
        borderRadius: BorderRadius.circular(20),
        child: InkWell(
          onTap: onTap,
          borderRadius: BorderRadius.circular(20),
          child: Padding(
            padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
            child: Text(
              count == null ? label : '$label  $count',
              style: TextStyle(
                fontSize: 13,
                color: AppColors.of(context).muted,
              ),
            ),
          ),
        ),
      ),
    );
  }
}

class _HabitCard extends ConsumerWidget {
  const _HabitCard({
    required this.habit,
    required this.today,
    required this.weekStart,
    required this.onPressed,
    required this.onOpen,
    this.doneKey,
    this.playEntrance = false,
    this.onEntranceStarted,
    this.dragIndex,
  });

  final HabitCardData habit;
  final DateTime today;
  final int weekStart;
  final VoidCallback onPressed;
  final VoidCallback onOpen;
  final GlobalKey<DoneButtonState>? doneKey;
  final bool playEntrance;
  final VoidCallback? onEntranceStarted;
  final int? dragIndex;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final ui = ref.watch(appUiProvider).value ?? AppUi.fallback;
    final color = habitColor(habit.color);
    final done = homeBucket(
          today: today,
          endDay: habit.endDay,
          todayCount: habit.todayCount,
          target: habit.target,
        ) ==
        HomeBucket.doneToday;
    return GestureDetector(
      onTap: onOpen,
      child: Container(
        clipBehavior: Clip.none,
        decoration: BoxDecoration(
          color: AppColors.of(context).card,
          borderRadius: BorderRadius.circular(24),
          boxShadow: (ui.homeBoard == 'week' ? ui.weekShadow : ui.yearShadow)
              ? const [
                  BoxShadow(color: Color(0x14000000), blurRadius: 18, offset: Offset(0, 8)),
                ]
              : const [],
        ),
        child: Stack(
          children: [
            if (dragIndex != null)
              Positioned.fill(child: ReorderableDelayedDragStartListener(
                index: dragIndex!, child: const ColoredBox(color: Colors.transparent),
              )),
            Padding(
              padding: const EdgeInsets.fromLTRB(12, 12, 12, 14),
              child: Column(children: [
            Listener(
              behavior: HitTestBehavior.opaque,
              child: RepaintBoundary(
              child: ui.homeBoard == 'week'
                  ? WeekBoard(
                      today: today,
                      weekStart: weekStart,
                      counts: habit.counts,
                      target: habit.target,
                      color: color,
                      ui: ui,
                      startDay: habit.startDay,
                      endDay: habit.endDay,
                    )
                  : HabitHeatmap(
                today: today,
                startDay: habit.startDay,
                endDay: habit.endDay,
                counts: habit.counts,
                target: habit.target,
                color: color,
                weekStart: weekStart,
                tintEmpty: ui.yearEmptyTheme,
                colorCompleted: ui.yearCompleteBackground,
              ),
            )),
            const SizedBox(height: 12),
            Row(
              children: [
                Container(
                  width: 54,
                  height: 54,
                  alignment: Alignment.center,
                  decoration: BoxDecoration(
                    color: habitTint(color, 0.38),
                    borderRadius: BorderRadius.circular(16),
                  ),
                  child: Text(habit.emoji, style: const TextStyle(fontSize: 26)),
                ),
                const SizedBox(width: 12),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        habit.name,
                        style: const TextStyle(fontSize: 17, fontWeight: FontWeight.w600),
                      ),
                      if ((habit.description ?? '').isNotEmpty) ...[
                        const SizedBox(height: 4),
                        Text(
                          habit.description!,
                          maxLines: 2,
                          overflow: TextOverflow.ellipsis,
                          style: TextStyle(
                            fontSize: 13,
                            height: 1.35,
                            color: AppColors.of(context).muted,
                          ),
                        ),
                      ],
                    ],
                  ),
                ),
                DoneButton(
                  key: doneKey,
                  done: done,
                  color: color,
                  count: habit.todayCount,
                  target: habit.target,
                  playEntrance: playEntrance && !done,
                  onEntranceStarted: onEntranceStarted,
                  onPressed: onPressed,
                ),
              ],
            ),
            ])),
          ],
        ),
      ),
    );
  }
}
