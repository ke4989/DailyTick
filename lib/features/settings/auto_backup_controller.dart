import 'dart:async';
import 'dart:convert';

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';
import 'package:flutter_secure_storage/flutter_secure_storage.dart';
import 'package:habitdone/data/auto_backup.dart';
import 'package:habitdone/data/installation_store.dart';
import 'package:habitdone/data/backup_crypto.dart';
import 'package:habitdone/data/webdav_client.dart';
import 'package:habitdone/features/home/home_controller.dart';

const _enabledKey = 'webdav_auto_enabled';
const _intervalKey = 'webdav_auto_interval';
const _encryptKey = 'webdav_auto_encrypt';
const _passwordKey = 'webdav_auto_password';
const _hashKey = 'webdav_auto_hash';
const _atKey = 'webdav_auto_at';
const _accountKey = 'webdav_auto_account';
const _keepKey = 'webdav_auto_keep';
const _urlKey = 'webdav_url';
const _userKey = 'webdav_user';
const _passKey = 'webdav_password';

const autoBackupIntervals = [15, 60, 360, 1440];

class AutoBackupView {
  const AutoBackupView({
    this.enabled = false,
    this.intervalMinutes = 60,
    this.keep = defaultAutoBackupKeep,
    this.encrypt = false,
    this.hasPassword = false,
    this.lastSuccess,
    this.phase = 'idle',
    this.detail = '',
  });

  final bool enabled;
  final int intervalMinutes;
  final int keep;
  final bool encrypt;
  final bool hasPassword;
  final DateTime? lastSuccess;
  final String phase;
  final String detail;

  AutoBackupView copyWith({
    bool? enabled,
    int? intervalMinutes,
    int? keep,
    bool? encrypt,
    bool? hasPassword,
    DateTime? lastSuccess,
    bool clearSuccess = false,
    String? phase,
    String? detail,
  }) {
    return AutoBackupView(
      enabled: enabled ?? this.enabled,
      intervalMinutes: intervalMinutes ?? this.intervalMinutes,
      keep: keep ?? this.keep,
      encrypt: encrypt ?? this.encrypt,
      hasPassword: hasPassword ?? this.hasPassword,
      lastSuccess: clearSuccess ? null : lastSuccess ?? this.lastSuccess,
      phase: phase ?? this.phase,
      detail: detail ?? this.detail,
    );
  }
}

final autoBackupProvider =
    NotifierProvider<AutoBackupController, AutoBackupView>(
      AutoBackupController.new,
    );

class AutoBackupController extends Notifier<AutoBackupView> {
  final _storage = const FlutterSecureStorage();
  var _resumed = true;
  var _generation = 0;
  var _running = false;
  var _networkFailures = 0;
  var _authBlocked = false;
  DateTime? _retryAt;

  @override
  AutoBackupView build() {
    Future<void>.microtask(load);
    return const AutoBackupView();
  }

  void noteForeground(bool resumed) {
    _resumed = resumed;
    if (resumed) {
      _authBlocked = false;
      consider(dirty: true);
    }
  }

  Future<void> load() async {
    final enabled = await _storage.read(key: _enabledKey) == '1';
    final interval =
        int.tryParse(await _storage.read(key: _intervalKey) ?? '') ?? 60;
    final keep =
        int.tryParse(await _storage.read(key: _keepKey) ?? '') ??
        defaultAutoBackupKeep;
    final encrypt = await _storage.read(key: _encryptKey) == '1';
    final password = await _readPassword();
    final at = DateTime.tryParse(await _storage.read(key: _atKey) ?? '');
    state = state.copyWith(
      enabled: enabled,
      intervalMinutes: autoBackupIntervals.contains(interval) ? interval : 60,
      keep: autoBackupKeepOptions.contains(keep) ? keep : defaultAutoBackupKeep,
      encrypt: encrypt,
      hasPassword: password != null && password.length >= 6,
      lastSuccess: at,
      phase: encrypt && (password == null || password.length < 6)
          ? 'needsPassword'
          : state.phase,
    );
  }

  Future<void> setEnabled(bool enabled) async {
    _generation += 1;
    await _storage.write(key: _enabledKey, value: enabled ? '1' : '0');
    state = state.copyWith(
      enabled: enabled,
      phase: enabled ? 'idle' : 'idle',
      detail: '',
    );
    if (enabled) {
      await consider(dirty: true);
    }
  }

  Future<void> setInterval(int minutes) async {
    if (!autoBackupIntervals.contains(minutes)) {
      return;
    }
    await _storage.write(key: _intervalKey, value: '$minutes');
    state = state.copyWith(intervalMinutes: minutes);
    await consider(dirty: true);
  }

  Future<void> setKeep(int keep) async {
    if (!autoBackupKeepOptions.contains(keep)) {
      return;
    }
    await _storage.write(key: _keepKey, value: '$keep');
    state = state.copyWith(keep: keep);
  }

  Future<void> enableEncryption(String password) async {
    _generation += 1;
    await _storage.write(key: _passwordKey, value: password);
    await _storage.write(key: _encryptKey, value: '1');
    state = state.copyWith(
      encrypt: true,
      hasPassword: true,
      phase: 'idle',
      detail: '',
    );
  }

  Future<void> disableEncryption() async {
    _generation += 1;
    await _storage.delete(key: _passwordKey);
    await _storage.write(key: _encryptKey, value: '0');
    state = state.copyWith(
      encrypt: false,
      hasPassword: false,
      phase: 'idle',
      detail: '',
    );
  }

  Future<void> noteAccount() async {
    _generation += 1;
    _authBlocked = false;
    _retryAt = null;
    await _storage.delete(key: _hashKey);
    await _storage.delete(key: _atKey);
    state = state.copyWith(clearSuccess: true, phase: 'idle', detail: '');
    await consider(dirty: true);
  }

  Future<void> rememberPlain(String plain) async {
    final hash = await backupDigest(plain);
    final account = await _account();
    await _storage.write(key: _hashKey, value: hash);
    await _storage.write(key: _accountKey, value: account);
  }

  Future<String> consider({required bool dirty}) async {
    if (_running) {
      return 'busy';
    }
    if (_authBlocked) {
      state = state.copyWith(phase: 'auth', detail: '需要重新检查 WebDAV 账号');
      return 'auth';
    }
    final view = state;
    final url = (await _storage.read(key: _urlKey) ?? '').trim();
    final user = await _storage.read(key: _userKey) ?? '';
    final webPassword = await _storage.read(key: _passKey) ?? '';
    final storedAccount = await _storage.read(key: _accountKey) ?? '';
    final account = '$url\n$user';
    final accountChanged = storedAccount.isNotEmpty && storedAccount != account;
    final lastHash = accountChanged ? null : await _storage.read(key: _hashKey);
    final password = view.encrypt ? await _readPassword() : null;
    if (view.encrypt && password == null) {
      state = state.copyWith(
        phase: 'needsPassword',
        detail: '需要重新设置自动备份密码',
        hasPassword: false,
      );
      return 'needsPassword';
    }
    if (view.enabled && url.isEmpty) {
      state = state.copyWith(phase: 'failed', detail: '请先填写服务器地址');
      return 'failed';
    }
    final gate = gateAutoBackup(
      enabled: view.enabled,
      resumed: _resumed,
      busy: false,
      encrypt: view.encrypt,
      hasPassword: password != null && password.length >= 6,
      now: DateTime.now(),
      lastSuccess: accountChanged ? null : view.lastSuccess,
      intervalMinutes: view.intervalMinutes,
      retryNotBefore: _retryAt,
    );
    if (gate == AutoGate.needsPassword) {
      state = state.copyWith(phase: 'needsPassword', detail: '需要重新设置自动备份密码');
      return 'needsPassword';
    }
    if (gate != AutoGate.ready) {
      return gate.name;
    }
    if (!dirty &&
        lastHash != null &&
        !accountChanged &&
        view.lastSuccess != null) {
      return 'unchanged';
    }
    if (!BackupLock.tryBegin()) {
      return 'busy';
    }
    _running = true;
    final generation = _generation;
    state = state.copyWith(phase: 'running', detail: '');
    bool still() => _generation == generation && state.enabled;
    try {
      final installationId = await ref.read(installationIdProvider.future);
      final attempt = await runAutoBackupOnce(
        enabled: true,
        resumed: true,
        busy: false,
        encrypt: view.encrypt,
        password: password,
        now: DateTime.now(),
        lastSuccess: null,
        intervalMinutes: view.intervalMinutes,
        retryNotBefore: null,
        lastHash: lastHash,
        accountChanged: accountChanged,
        exportPlain: () => ref.read(habitRepositoryProvider).exportBackup(),
        encode: (plain) async {
          if (!view.encrypt) {
            return utf8.encode(plain);
          }
          return utf8.encode(await sealBackup(plain, password!));
        },
        keep: view.keep,
        installationId: installationId,
        client: await _autoClient(url, user, webPassword, installationId),
        stillCurrent: still,
      );
      if (attempt.outcome == 'uploaded' &&
          attempt.uploadedHash != null &&
          still()) {
        final now = DateTime.now();
        await _storage.write(key: _hashKey, value: attempt.uploadedHash!);
        await _storage.write(key: _atKey, value: now.toIso8601String());
        await _storage.write(key: _accountKey, value: account);
        _networkFailures = 0;
        _retryAt = null;
        state = state.copyWith(
          lastSuccess: now,
          phase: attempt.cleanupFailed ? 'cleanup' : 'ok',
          detail: attempt.cleanupDetail,
        );
        return 'uploaded';
      }
      if (attempt.outcome == 'unchanged') {
        if (state.phase != 'cleanup') {
          state = state.copyWith(
            phase: view.lastSuccess == null ? 'idle' : 'ok',
            detail: '',
          );
        }
        return 'unchanged';
      }
      if (attempt.outcome == 'needsPassword') {
        state = state.copyWith(phase: 'needsPassword', detail: '需要重新设置自动备份密码');
        return 'needsPassword';
      }
      if (attempt.failure != null) {
        _recordFailure(attempt.failure!);
        return 'failed';
      }
      if (!still()) {
        state = state.copyWith(phase: 'idle', detail: '');
        return 'stale';
      }
      state = state.copyWith(phase: 'idle', detail: '');
      return attempt.outcome;
    } on Object {
      state = state.copyWith(phase: 'failed', detail: '自动备份失败');
      return 'failed';
    } finally {
      _running = false;
      BackupLock.end();
    }
  }

  void _recordFailure(WebDavException error) {
    logWebDav(error);
    if (error.kind == 'http' && (error.status == 401 || error.status == 403) ||
        error.kind == 'tls') {
      _authBlocked = true;
      state = state.copyWith(phase: 'auth', detail: error.message);
      return;
    }
    _networkFailures += 1;
    final delay = autoRetryDelay(error.kind, _networkFailures);
    _retryAt = delay == null ? null : DateTime.now().add(delay);
    state = state.copyWith(phase: 'failed', detail: error.message);
  }

  Future<WebDavClient> _autoClient(
    String url,
    String user,
    String webPassword,
    String installationId,
  ) async {
    Future<WebDavResponse> send(WebDavRequest request) {
      return sendWebDav(request).timeout(
        const Duration(seconds: 40),
        onTimeout: () =>
            throw const WebDavException('上传超时', stage: 'put', kind: 'timeout'),
      );
    }

    final root = WebDavClient(
      baseUrl: url,
      username: user,
      password: webPassword,
      send: send,
    );
    await root.ensureFolder();
    final parent = root.directory(autoBackupDirectory);
    await parent.ensureFolder();
    return parent.directory(installationId);
  }

  Future<String?> _readPassword() async {
    try {
      return await _storage.read(key: _passwordKey);
    } on Object {
      return null;
    }
  }

  Future<String> _account() async {
    final url = (await _storage.read(key: _urlKey) ?? '').trim();
    final user = await _storage.read(key: _userKey) ?? '';
    return '$url\n$user';
  }
}

class AutoBackupHost extends ConsumerStatefulWidget {
  const AutoBackupHost({required this.child, super.key});

  final Widget child;

  @override
  ConsumerState<AutoBackupHost> createState() => _AutoBackupHostState();
}

class _AutoBackupHostState extends ConsumerState<AutoBackupHost>
    with WidgetsBindingObserver {
  Timer? _tick;
  Timer? _quiet;
  var _resumed = true;
  var _checked = false;
  var _writes = 0;
  StreamSubscription<dynamic>? _updates;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addObserver(this);
    _tick = Timer.periodic(const Duration(minutes: 1), (_) => _kick());
    _updates = ref.read(databaseProvider).tableUpdates().listen((_) {
      _writes += 1;
      _quiet?.cancel();
      _quiet = Timer(const Duration(seconds: 12), _kick);
    });
    WidgetsBinding.instance.addPostFrameCallback((_) => _kick());
  }

  @override
  void dispose() {
    WidgetsBinding.instance.removeObserver(this);
    _tick?.cancel();
    _quiet?.cancel();
    _updates?.cancel();
    super.dispose();
  }

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    final resumed = state == AppLifecycleState.resumed;
    _resumed = resumed;
    ref.read(autoBackupProvider.notifier).noteForeground(resumed);
  }

  Future<void> _kick() async {
    if (!_resumed) {
      return;
    }
    if (_quiet?.isActive ?? false) {
      return;
    }
    final seen = _writes;
    final outcome = await ref
        .read(autoBackupProvider.notifier)
        .consider(dirty: !_checked || seen > 0);
    _checked = true;
    if ((outcome == 'uploaded' || outcome == 'unchanged') && _writes == seen) {
      _writes = 0;
    }
  }

  @override
  Widget build(BuildContext context) => widget.child;
}
