import 'package:flutter/foundation.dart';
import 'package:flutter/widgets.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:habitdone/data/secure_window.dart';
import 'package:habitdone/data/storage_auth.dart';
import 'package:habitdone/features/home/storage_auth_provider.dart';
import 'package:habitdone/features/home/storage_navigation.dart';

enum StorageCover { none, inactive, locked, preparing, unavailable }

/// Hit-test barriers alone do not cancel a pointer that was already pressed.
class PrivacyPointers {
  PrivacyPointers(this.cancelPointer);
  final void Function(int) cancelPointer;
  final _active = <int>{};
  void down(int pointer) => _active.add(pointer);
  void end(int pointer) => _active.remove(pointer);
  void cancel() {
    final pointers = _active.toList();
    _active.clear();
    for (final pointer in pointers) {
      cancelPointer(pointer);
    }
  }
}

final storagePrivacyProvider = Provider<StoragePrivacy>((ref) {
  final android = !kIsWeb && defaultTargetPlatform == TargetPlatform.android;
  final window = SecureWindow(
    android ? setNativeSecureWindow : (_) async => true,
    beforeClear: android ? () => WidgetsBinding.instance.endOfFrame : null,
  );
  final privacy = StoragePrivacy(
    ref.watch(storageAuthProvider),
    ref.watch(storageNavigationProvider),
    window,
  );
  if (android) setScreenLockHandler(() => privacy.auth.leaveForeground());
  ref.onDispose(() {
    if (android) setScreenLockHandler(null);
    privacy.dispose();
    window.dispose();
  });
  return privacy;
});

class StoragePrivacy extends ChangeNotifier {
  StoragePrivacy(this.auth, this.navigation, this.window) {
    auth.addListener(_sync);
    navigation.addListener(_sync);
    window.addListener(_sync);
    _sync();
  }
  final StorageAuth auth;
  final StorageNavigation navigation;
  final SecureWindow window;
  StorageCover cover = StorageCover.none;
  bool _stagedExpansion = false;
  bool expansionFailed = false;
  bool get requiresSecure =>
      auth.enabled &&
      (auth.expanded || navigation.hasProtectedRoutes || _stagedExpansion);

  Future<bool> expandHome(Future<bool> Function() password) async {
    expansionFailed = false;
    try {
      return await auth.requestExpansion(
        password,
        prepare: () async {
          _stagedExpansion = true;
          _sync();
          await window.synchronize(true);
          expansionFailed = !window.protected;
          return !expansionFailed;
        },
      );
    } finally {
      _stagedExpansion = false;
      _sync();
    }
  }

  void _sync() {
    window.canClear = auth.interactive;
    window.synchronize(requiresSecure);
    final visibleScope = auth.expanded || navigation.hasProtectedRoutes;
    final next = !requiresSecure || !visibleScope
        ? StorageCover.none
        : !window.protected
        ? (window.failed ? StorageCover.unavailable : StorageCover.preparing)
        : navigation.hasProtectedRoutes &&
              (!auth.ready || !auth.granted || !auth.foreground)
        ? StorageCover.locked
        : auth.obscured
        ? StorageCover.inactive
        : StorageCover.none;
    navigation.setBlocked(next != StorageCover.none);
    if (next != cover) {
      cover = next;
      notifyListeners();
    }
  }

  Future<void> retryWindow() => window.synchronize(requiresSecure, retry: true);

  @override
  void dispose() {
    auth.removeListener(_sync);
    navigation.removeListener(_sync);
    window.removeListener(_sync);
    super.dispose();
  }
}
