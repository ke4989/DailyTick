import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:habitdone/data/launcher_icons.dart';

class LauncherIconChoice {
  const LauncherIconChoice(this.icon, {this.busy = false});
  final AppLauncherIcon icon;
  final bool busy;
}

// Riverpod can retain previous data in AsyncError. It is not authoritative
// after an unreadable native failure and must not produce a selected image.
LauncherIconChoice? launcherIconChoice(AsyncValue<LauncherIconChoice> state) =>
    !state.hasError && state.hasValue ? state.requireValue : null;

final launcherIconStoreProvider = Provider<LauncherIconStore>(
  (ref) => const PlatformLauncherIcons(),
);
final launcherIconProvider =
    AsyncNotifierProvider<LauncherIconController, LauncherIconChoice>(
      LauncherIconController.new,
    );

class LauncherIconController extends AsyncNotifier<LauncherIconChoice> {
  @override
  Future<LauncherIconChoice> build() async =>
      LauncherIconChoice(await ref.watch(launcherIconStoreProvider).read());

  bool get _busy => state.isLoading || launcherIconChoice(state)?.busy == true;

  void _begin() {
    final previous = launcherIconChoice(state);
    state = previous == null
        ? const AsyncLoading()
        : AsyncData(LauncherIconChoice(previous.icon, busy: true));
  }

  Future<void> refresh() async {
    if (_busy) return;
    _begin();
    try {
      final actual = await ref.read(launcherIconStoreProvider).read();
      if (!ref.mounted) return;
      state = AsyncData(LauncherIconChoice(actual));
    } catch (error, stack) {
      if (!ref.mounted) return;
      state = AsyncError(error, stack);
    }
  }

  Future<void> select(AppLauncherIcon icon) async {
    if (_busy) return;
    _begin();
    final store = ref.read(launcherIconStoreProvider);
    try {
      final actual = await store.select(icon);
      if (!ref.mounted) return;
      state = AsyncData(LauncherIconChoice(actual));
    } catch (error, stack) {
      if (!ref.mounted) return;
      // Reconcile after native rollback/partial failure, without optimistic state.
      try {
        final actual = await store.read();
        if (!ref.mounted) return;
        state = AsyncData(LauncherIconChoice(actual));
      } catch (readError, readStack) {
        if (!ref.mounted) return;
        state = AsyncError(readError, readStack);
      }
      Error.throwWithStackTrace(error, stack);
    }
  }
}
