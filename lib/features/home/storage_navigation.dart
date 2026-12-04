import 'dart:async';

import 'package:flutter/widgets.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:habitdone/data/storage_auth.dart';

final storageNavigationProvider = Provider<StorageNavigation>((ref) {
  final navigation = StorageNavigation();
  ref.onDispose(navigation.dispose);
  return navigation;
});

/// Keeps protected routes mounted across revocation. Their controllers own drafts.
class StorageNavigation extends NavigatorObserver with ChangeNotifier {
  StorageNavigation({this.removeRoute});
  final void Function(Route<dynamic>)? removeRoute;
  final _routes = <Route<dynamic>>[];
  final _protected = <Route<dynamic>>{};
  final _runs = <_StorageRun>{};
  final _pops = <ModalRoute<dynamic>, _StoragePopEntry>{};
  bool _blocked = false, _disposed = false;
  VoidCallback? onBlockedBack;
  bool get hasProtectedRoutes => _runs.isNotEmpty || _protected.isNotEmpty;

  void _publish() {
    scheduleMicrotask(() {
      if (!_disposed) notifyListeners();
    });
  }

  void setBlocked(bool value) {
    _blocked = value;
    for (final entry in _pops.values) {
      entry.canPopNotifier.value = !value;
    }
  }

  void _protect(Route<dynamic> route) {
    _protected.add(route);
    if (route is ModalRoute<dynamic>) {
      final entry = _StoragePopEntry(!_blocked, () => onBlockedBack?.call());
      _pops[route] = entry;
      route.registerPopEntry(entry);
    }
  }

  void _retire(Route<dynamic> route) {
    for (final run in _runs) {
      if (run.root == route) {
        run.exitEpoch = run.auth.epoch;
        run.exitAuthorized =
            !run.auth.enabled || (run.auth.granted && run.auth.interactive);
      }
    }
    _routes.remove(route);
    final entry = _pops.remove(route);
    if (route is ModalRoute<dynamic> && entry != null) {
      route.unregisterPopEntry(entry);
      entry.canPopNotifier.dispose();
    }
    if (!_protected.contains(route)) return;
    // Pop completes before its reverse animation; keep FLAG_SECURE until the
    // protected surface's overlay entries have actually gone away.
    if (route is TransitionRoute<dynamic>) {
      route.completed.then((_) {
        _protected.remove(route);
        _publish();
      });
    } else {
      _protected.remove(route);
    }
    _publish();
  }

  @override
  void didPush(Route<dynamic> route, Route<dynamic>? previousRoute) {
    _routes.add(route);
    if (_runs.isNotEmpty) {
      for (final run in _runs) {
        run.root ??= route;
      }
      _protect(route);
      _publish();
    }
  }

  @override
  void didPop(Route<dynamic> route, Route<dynamic>? previousRoute) =>
      _retire(route);
  @override
  void didRemove(Route<dynamic> route, Route<dynamic>? previousRoute) =>
      _retire(route);
  @override
  void didReplace({Route<dynamic>? newRoute, Route<dynamic>? oldRoute}) {
    final protected = oldRoute != null && _protected.contains(oldRoute);
    final index = oldRoute == null ? -1 : _routes.indexOf(oldRoute);
    if (oldRoute != null) _retire(oldRoute);
    if (newRoute != null) {
      if (index < 0) {
        _routes.add(newRoute);
      } else {
        _routes.insert(index, newRoute);
      }
      if (protected || _runs.isNotEmpty) _protect(newRoute);
    }
    _publish();
  }

  Future<T?> run<T>(StorageAuth auth, Future<T?> Function() action) async {
    if (auth.enabled && (!auth.ready || !auth.expanded || auth.obscured)) {
      return null;
    }
    final run = _StorageRun(auth);
    _runs.add(run);
    // Synchronous notification stages the opaque cover before route creation.
    notifyListeners();
    try {
      final result = await action();
      // A user may save the retained editor after fresh reauthentication. Only
      // an authorized route exit in the current epoch can accept that result;
      // an unrelated late Future still needs the original entry epoch.
      return !auth.enabled ||
              (auth.granted &&
                  auth.interactive &&
                  auth.epoch == (run.exitEpoch ?? run.entryEpoch) &&
                  run.exitAuthorized != false)
          ? result
          : null;
    } finally {
      _runs.remove(run);
      _publish();
    }
  }

  void returnHome(StorageAuth auth) {
    auth.lock();
    final first = _routes.indexWhere(_protected.contains);
    if (first < 0) return;
    for (final route in _routes.skip(first).toList().reversed) {
      if (removeRoute != null) {
        removeRoute!(route);
      } else {
        navigator?.removeRoute(route);
      }
    }
  }

  @override
  void dispose() {
    _disposed = true;
    onBlockedBack = null;
    super.dispose();
  }
}

class _StorageRun {
  _StorageRun(this.auth) : entryEpoch = auth.epoch;
  final StorageAuth auth;
  final int entryEpoch;
  Route<dynamic>? root;
  int? exitEpoch;
  bool? exitAuthorized;
}

class _StoragePopEntry extends PopEntry<dynamic> {
  _StoragePopEntry(bool canPop, this.blockedBack)
    : canPopNotifier = ValueNotifier(canPop);
  final VoidCallback blockedBack;
  @override
  final ValueNotifier<bool> canPopNotifier;
  @override
  void onPopInvokedWithResult(bool didPop, dynamic result) {
    if (!didPop) blockedBack();
  }
}
