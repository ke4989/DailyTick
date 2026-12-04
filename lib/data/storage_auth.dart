import 'dart:async';
import 'dart:convert';
import 'dart:isolate';
import 'dart:math';

import 'package:cryptography/cryptography.dart';
import 'package:flutter/foundation.dart';

const storagePasswordIterations = 600000;
const storageReverifyMinutes = [
  1,
  3,
  5,
  10,
  30,
  0,
]; // 0: foreground only, unlimited.

String? storagePasswordError(String password, String confirmation) {
  if (password.trim().isEmpty || password.runes.length < 6) {
    return '密码至少 6 个字符，不能全为空白';
  }
  if (password != confirmation) return '两次密码不一致';
  return null;
}

abstract interface class StorageAuthStore {
  Future<String?> read();
  Future<void> write(String value);
}

abstract interface class StorageBiometrics {
  Future<bool> available();
  Future<bool> authenticate();
  Future<void> cancel();
}

Future<String> _derive(String password, List<int> salt) =>
    Isolate.run(() async {
      final key =
          await Pbkdf2(
            macAlgorithm: Hmac.sha256(),
            iterations: storagePasswordIterations,
            bits: 256,
          ).deriveKeyFromPassword(
            password: password,
            nonce: [...utf8.encode('dailytick-home-storage-v1:'), ...salt],
          );
      return base64Encode(await key.extractBytes());
    });

bool _same(String a, String b) {
  final x = base64Decode(a), y = base64Decode(b);
  if (x.length != y.length) return false;
  var difference = 0;
  for (var i = 0; i < x.length; i++) {
    difference |= x[i] ^ y[i];
  }
  return difference == 0;
}

/// Device-only UI gate. Does not encrypt habits or authorize other data paths.
class StorageAuth extends ChangeNotifier {
  StorageAuth(
    this.store,
    this.biometrics, {
    DateTime Function()? clock,
    this.monotonic,
  }) : clock = clock ?? DateTime.now;
  final StorageAuthStore store;
  final StorageBiometrics biometrics;
  final DateTime Function() clock;
  final Duration Function()? monotonic;
  final _stopwatch = Stopwatch()..start();
  Duration? _verifiedAt, _grantLifetime;
  bool _foreground = true, _opening = false, _managementGranted = false;
  bool _inactive = false, _deferExpansion = false;
  bool get obscured => enabled && _inactive && !biometricPending;
  bool get interactive => foreground && (!_inactive || biometricPending);
  Duration get _elapsed => monotonic?.call() ?? _stopwatch.elapsed;
  Map<String, dynamic>? _record;
  bool ready = false, busy = false, expanded = false, granted = false;
  bool biometricPending = false;
  String? error;
  int _epoch = 0;
  bool _disposed = false;
  bool get enabled => _record?['enabled'] == true;
  bool get biometricEnabled => enabled && _record?['biometricEnabled'] == true;
  int get reverifyMinutes => _record?['reverifyMinutes'] as int? ?? 3;
  bool get foreground => _foreground && !_disposed;
  bool get hasValidSession =>
      ready &&
      enabled &&
      foreground &&
      _verifiedAt != null &&
      (_grantLifetime == null || _elapsed - _verifiedAt! < _grantLifetime!);
  int get epoch => _epoch;
  DateTime get retryAt =>
      DateTime.fromMillisecondsSinceEpoch(_record?['retryAt'] as int? ?? 0);
  void _publish() {
    if (!_disposed) notifyListeners();
  }

  Future<void> load() async {
    try {
      final raw = await store.read();
      if (raw != null) {
        final parsed = jsonDecode(raw);
        if (parsed is! Map ||
            parsed['version'] != 1 ||
            parsed['enabled'] is! bool ||
            parsed['salt'] is! String ||
            base64Decode(parsed['salt'] as String).length != 16 ||
            parsed['hash'] is! String ||
            base64Decode(parsed['hash'] as String).length != 32 ||
            parsed['failures'] is! int ||
            parsed['retryAt'] is! int ||
            (parsed.containsKey('biometricEnabled') &&
                parsed['biometricEnabled'] is! bool) ||
            (parsed.containsKey('reverifyMinutes') &&
                (parsed['reverifyMinutes'] is! int ||
                    !storageReverifyMinutes.contains(
                      parsed['reverifyMinutes'],
                    )))) {
          throw const FormatException('Invalid storage authentication record');
        }
        _record = Map<String, dynamic>.from(parsed);
      }
      ready = true;
      error = null;
    } catch (_) {
      ready = false;
      error = '无法读取收纳区保护配置，请稍后重试';
    }
    _publish();
  }

  void collapse() {
    expanded = false;
    _publish();
  }

  void openUnprotected() {
    if (ready && !enabled && !busy) {
      expanded = true;
      _publish();
    }
  }

  void resume() {
    _foreground = true;
    _inactive = false;
    _publish();
  }

  void leaveForeground({bool inactive = false}) {
    if (inactive) {
      _inactive = enabled;
      // Preserve an earned grant and its fixed deadline. Only the actual native
      // prompt may finish authentication while focus is temporarily elsewhere.
      if (!biometricPending && (busy || _opening)) _epoch++;
      _publish();
      return;
    }
    _foreground = false;
    _inactive = false;
    lock();
  }

  bool openCached() {
    if (busy || !hasValidSession) return false;
    expanded = true;
    _publish();
    return true;
  }

  void _authorize(bool expand) {
    granted = true;
    _managementGranted = !expand;
    expanded = expand && !_deferExpansion;
    _verifiedAt = _elapsed;
    _grantLifetime = reverifyMinutes == 0
        ? null
        : Duration(minutes: reverifyMinutes);
  }

  /// Owns the daily flow, including fallback. Its callback must not start a new epoch.
  Future<bool> requestExpansion(
    Future<bool> Function() password, {
    Future<bool> Function()? prepare,
  }) async {
    if (!ready || !interactive || busy || _opening) return false;
    if (!enabled) {
      openUnprotected();
      return expanded;
    }
    final cached = hasValidSession;
    if (cached && prepare == null) return openCached();
    _opening = true;
    _deferExpansion = prepare != null;
    error = null;
    if (!cached) lock();
    final token = _epoch;
    try {
      if (!cached) {
        var ok = biometricEnabled && await verifyBiometric(expand: true);
        if (!foreground || token != _epoch) return false;
        if (!ok) ok = await password();
        if (!ok || !foreground || token != _epoch || !granted) return false;
      }
      if (prepare != null) {
        if (!await prepare() || !foreground || token != _epoch) return false;
        // A native prompt can finish just before Android delivers resumed.
        if (!interactive) {
          final resumed = Completer<bool>();
          void changed() {
            if (!resumed.isCompleted &&
                (token != _epoch || !foreground || interactive)) {
              resumed.complete(token == _epoch && foreground && interactive);
            }
          }

          addListener(changed);
          try {
            changed();
            if (!await resumed.future) return false;
          } finally {
            removeListener(changed);
          }
        }
        if (!granted || !hasValidSession || !interactive || token != _epoch) {
          return false;
        }
        expanded = true;
        _publish();
      }
      return expanded;
    } finally {
      _opening = false;
      _deferExpansion = false;
    }
  }

  /// Inactive also hides existing content; the OS biometric prompt itself can
  /// make the activity inactive. Paused/hidden always invalidate its result.
  void lock({bool inactive = false, bool deferNotification = false}) {
    expanded = false;
    granted = false;
    _managementGranted = false;
    _verifiedAt = null;
    _grantLifetime = null;
    if (!(inactive && biometricPending)) {
      _epoch++;
      if (biometricPending) {
        biometrics.cancel().catchError((Object _) {});
      }
    }
    // Route/overlay listeners must not setState during widget finalization.
    if (deferNotification) {
      scheduleMicrotask(_publish);
    } else {
      _publish();
    }
  }

  Future<bool> verifyPassword(String password, {bool expand = false}) async {
    if (!ready || !enabled || busy || !interactive) return false;
    if (clock().isBefore(retryAt)) {
      error = '尝试过多，请稍后再试';
      _publish();
      return false;
    }
    final token = _epoch;
    busy = true;
    error = null;
    _publish();
    try {
      final record = Map<String, dynamic>.from(_record!);
      final hash = await _derive(
        password,
        base64Decode(record['salt'] as String),
      );
      if (_disposed || token != _epoch) return false;
      final ok = _same(hash, record['hash'] as String);
      record['failures'] = ok ? 0 : (record['failures'] as int) + 1;
      record['retryAt'] = !ok && (record['failures'] as int) >= 5
          ? clock().add(const Duration(seconds: 30)).millisecondsSinceEpoch
          : 0;
      await _save(record);
      if (_disposed || token != _epoch) return false;
      if (ok) {
        _authorize(expand);
      } else {
        error = clock().isBefore(retryAt) ? '尝试过多，请 30 秒后再试' : '密码不正确';
      }
      return ok;
    } catch (_) {
      error = '无法验证收纳区密码';
      return false;
    } finally {
      busy = false;
      _publish();
    }
  }

  Future<bool> verifyBiometric({bool expand = false}) async {
    if (!ready || !biometricEnabled || busy || !interactive) return false;
    final token = _epoch;
    busy = true;
    error = null;
    _publish();
    try {
      final available = await biometrics.available();
      if (_disposed || token != _epoch || !biometricEnabled) return false;
      if (!available) {
        error = '生物识别不可用，请使用收纳区密码';
        return false;
      }
      biometricPending = true;
      final ok = await biometrics.authenticate();
      if (_disposed || token != _epoch || !biometricEnabled) return false;
      if (ok) {
        _authorize(expand);
      } else {
        error = '验证已取消或未通过';
      }
      return ok;
    } catch (_) {
      error = '生物识别不可用，请使用收纳区密码';
      return false;
    } finally {
      busy = false;
      biometricPending = false;
      _publish();
    }
  }

  Future<bool> setPassword(String password, String confirmation) async {
    if (!ready || busy || !interactive || (enabled && !_managementGranted)) {
      return false;
    }
    error = storagePasswordError(password, confirmation);
    if (error != null) {
      _publish();
      return false;
    }
    final token = _epoch;
    busy = true;
    _publish();
    try {
      final random = Random.secure();
      final salt = List<int>.generate(16, (_) => random.nextInt(256));
      final hash = await _derive(password, salt);
      if (_disposed || token != _epoch) return false;
      await _save({
        'biometricEnabled': biometricEnabled,
        'reverifyMinutes': reverifyMinutes,
        'version': 1,
        'enabled': true,
        'salt': base64Encode(salt),
        'hash': hash,
        'failures': 0,
        'retryAt': 0,
      });
      lock();
      return true;
    } catch (_) {
      error = '密码未保存，请重试';
      return false;
    } finally {
      busy = false;
      _publish();
    }
  }

  Future<bool> disable() async {
    if (!ready || busy || !interactive || !enabled || !_managementGranted) {
      return false;
    }
    busy = true;
    _publish();
    try {
      await _save({..._record!, 'enabled': false, 'biometricEnabled': false});
      lock();
      return true;
    } catch (_) {
      error = '未能关闭身份验证';
      return false;
    } finally {
      busy = false;
      _publish();
    }
  }

  Future<bool> setBiometricEnabled(bool value) async {
    if (!ready || !enabled || busy || !interactive || !_managementGranted) {
      return false;
    }
    if (_opening) lock();
    final token = _epoch;
    busy = true;
    error = null;
    _publish();
    try {
      if (value && !await biometrics.available()) {
        error = '设备不支持或尚未录入生物识别';
        return false;
      }
      if (_disposed || token != _epoch) return false;
      await _save({..._record!, 'biometricEnabled': value});
      // Consume this confirmation and invalidate requests from the old policy,
      // without extending or clearing an otherwise valid foreground deadline.
      _managementGranted = false;
      _epoch++;
      return true;
    } catch (_) {
      error = '生物识别设置未保存，请重试';
      return false;
    } finally {
      busy = false;
      _publish();
    }
  }

  Future<bool> setReverifyMinutes(int minutes) async {
    if (!ready ||
        !enabled ||
        busy ||
        !interactive ||
        !storageReverifyMinutes.contains(minutes)) {
      return false;
    }
    if (_opening) lock();
    busy = true;
    error = null;
    _publish();
    try {
      await _save({..._record!, 'reverifyMinutes': minutes});
      // A new policy may shorten an existing grant, never extend it. A fresh
      // successful verification is required to earn the new, longer lifetime.
      if (_verifiedAt != null) {
        final limit = minutes == 0 ? null : Duration(minutes: minutes);
        if (limit != null &&
            (_grantLifetime == null || limit < _grantLifetime!)) {
          _grantLifetime = limit;
        }
        if (!hasValidSession) lock();
      }
      return true;
    } catch (_) {
      error = '再次验证时间未保存，请重试';
      return false;
    } finally {
      busy = false;
      _publish();
    }
  }

  Future<void> _save(Map<String, dynamic> value) async {
    final encoded = jsonEncode(value);
    try {
      await store.write(encoded);
      if (await store.read() != encoded) {
        throw StateError('Authentication storage verification failed');
      }
      _record = value;
    } catch (_) {
      ready = false;
      lock();
      rethrow;
    }
  }

  @override
  void dispose() {
    _disposed = true;
    _epoch++;
    expanded = granted = _managementGranted = false;
    _verifiedAt = _grantLifetime = null;
    super.dispose();
  }
}
