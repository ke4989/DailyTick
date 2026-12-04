import 'dart:async';

import 'package:flutter/foundation.dart';
import 'package:flutter/services.dart';

const secureWindowChannel = MethodChannel(
  'top.ke4989.dailytick/storage-privacy',
);

void setScreenLockHandler(VoidCallback? onLocked) {
  secureWindowChannel.setMethodCallHandler(
    onLocked == null
        ? null
        : (call) async {
            if (call.method == 'screenLocked') onLocked();
          },
  );
}

Future<bool> setNativeSecureWindow(bool enabled) async {
  try {
    return await secureWindowChannel.invokeMethod<bool>('setSecure', enabled) ==
        true;
  } on PlatformException {
    return false;
  } on MissingPluginException {
    return false;
  }
}

/// One serialized writer. A failed or stale acknowledgment never reveals content.
class SecureWindow extends ChangeNotifier {
  SecureWindow(this.setNative, {this.beforeClear});
  final Future<bool> Function(bool) setNative;
  final Future<void> Function()? beforeClear;
  bool required = false, failed = false;
  bool canClear = true;
  bool? _applied;
  int _generation = 0;
  bool _disposed = false;
  Future<void>? _work;
  bool get protected => required && _applied == true && !failed;

  Future<void> synchronize(bool value, {bool retry = false}) {
    if (_disposed) return Future.value();
    if (required != value || retry) {
      required = value;
      failed = false;
      if (retry) {
        _generation++;
        _applied = null;
      }
    }
    if (_work != null) return _work!;
    if ((!required && !canClear) || _applied == required || failed) {
      return Future.value();
    }
    final done = Completer<void>();
    _work = done.future;
    unawaited(_flush(done));
    notifyListeners();
    return done.future;
  }

  Future<void> _flush(Completer<void> done) async {
    try {
      while (!_disposed && _applied != required) {
        final target = required, generation = _generation;
        if (!target && !canClear) break;
        if (!target && beforeClear != null) {
          // A safe Flutter frame must replace the previous private frame first.
          // If background rendering is suspended, keep the native flag set.
          await beforeClear!();
          if (_disposed || !canClear) break;
          if (target != required || generation != _generation) continue;
        }
        if (!target) {
          _applied = null;
          notifyListeners();
        }
        final ok = await setNative(target);
        if (_disposed) break;
        if (generation != _generation) continue;
        if (ok) {
          _applied = target;
        } else {
          _applied = null;
          if (target == required) {
            failed = true;
            break;
          }
        }
      }
    } finally {
      _work = null;
      done.complete();
      if (!_disposed) notifyListeners();
    }
  }

  @override
  void dispose() {
    _disposed = true;
    super.dispose();
  }
}
