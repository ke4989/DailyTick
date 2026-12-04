import 'dart:async';
import 'dart:convert';

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_secure_storage/flutter_secure_storage.dart';
import 'package:habitdone/data/auto_backup.dart';
import 'package:habitdone/data/backup_source.dart';
import 'package:habitdone/data/installation_store.dart';
import 'package:habitdone/data/backup_crypto.dart';
import 'package:habitdone/data/local_backup.dart';
import 'package:habitdone/data/webdav_client.dart';
import 'package:habitdone/features/settings/auto_backup_controller.dart';
import 'package:habitdone/features/common/app_notice.dart';
import 'package:habitdone/features/home/home_controller.dart';
import 'package:habitdone/features/settings/backup_flow.dart';
import 'package:habitdone/features/settings/cloud_backup_page.dart';
import 'package:habitdone/theme/app_theme.dart';
import 'package:material_ui/material_ui.dart';

String _accountKey(String url, String user) => [url.trim(), user].join(String.fromCharCode(10));

const _urlKey = 'webdav_url';
const _userKey = 'webdav_user';
const _passKey = 'webdav_password';

class WebDavPage extends ConsumerStatefulWidget {
  const WebDavPage({super.key});

  @override
  ConsumerState<WebDavPage> createState() => _WebDavPageState();
}

class _WebDavPageState extends ConsumerState<WebDavPage> {
  final _storage = const FlutterSecureStorage();
  final _names = BackupNameSequence();
  final _url = TextEditingController();
  final _user = TextEditingController();
  final _password = TextEditingController();
  var _busy = false;
  var _ready = false;
  var _account = '';

  @override
  void initState() {
    super.initState();
    _load();
  }

  @override
  void dispose() {
    _url.dispose();
    _user.dispose();
    _password.dispose();
    super.dispose();
  }

  Future<void> _load() async {
    _url.text = await _storage.read(key: _urlKey) ?? '';
    _user.text = await _storage.read(key: _userKey) ?? '';
    _password.text = await _storage.read(key: _passKey) ?? '';
    _account = _accountKey(_url.text, _user.text);
    if (mounted) {
      setState(() => _ready = true);
    }
  }

  WebDavClient _client() {
    return WebDavClient(
      baseUrl: _url.text,
      username: _user.text,
      password: _password.text,
      send: sendWebDav,
    );
  }

  Future<void> _saveAccount() async {
    final next = _accountKey(_url.text, _user.text);
    await _storage.write(key: _urlKey, value: _url.text.trim());
    await _storage.write(key: _userKey, value: _user.text);
    await _storage.write(key: _passKey, value: _password.text);
    if (next != _account) {
      _account = next;
      await ref.read(autoBackupProvider.notifier).noteAccount();
    }
  }

  Future<void> _check() async {
    await _run(() async {
      await _saveAccount();
      await _client().check();
      if (mounted) {
        showAppNotice(context, '已连接', kind: AppNoticeKind.success);
      }
    });
  }

  Future<void> _upload() async {
    final choice = await askExportChoice(context);
    if (choice == null || !mounted) {
      return;
    }
    await _run(() async {
      await _saveAccount();
      final client = _client();
      final moment = DateTime.now();
      final name = _names.next(moment);
      if (await client.exists(name)) {
        if (!mounted) {
          return;
        }
        final replace = await showDialog<bool>(
          context: context,
          builder: (context) => AlertDialog(
            title: const Text('远端已有同名文件'),
            content: Text('要覆盖 $name 吗？'),
            actions: [
              TextButton(onPressed: () => Navigator.pop(context, false), child: const Text('取消')),
              FilledButton(onPressed: () => Navigator.pop(context, true), child: const Text('覆盖')),
            ],
          ),
        );
        if (replace != true) {
          return;
        }
      }
      final plain = await ref.read(habitRepositoryProvider).exportBackup();
      if (!mounted) {
        return;
      }
      final payload = choice.password == null
          ? plain
          : await runBusy(context, '正在加密…', () => sealBackup(plain, choice.password!));
      if (!mounted) {
        return;
      }
      final installationId = await ref.read(installationIdProvider.future);
      if (!mounted) {
        return;
      }
      var sourceSaved = true;
      await runBusy(context, '正在上传…', () async {
        final bytes = utf8.encode(payload);
        await client.put(name, bytes);
        try {
          await client.put(manualSourceName(name, installationId), utf8.encode(installationId));
        } on WebDavException {
          sourceSaved = false;
        }
      });
      _names.commit(moment);
      await ref.read(autoBackupProvider.notifier).rememberPlain(plain);
      if (mounted) {
        showAppNotice(
          context,
          manualUploadNotice(sourceSaved: sourceSaved),
          kind: sourceSaved ? AppNoticeKind.success : AppNoticeKind.warning,
        );
      }
    });
  }

  Future<void> _openCloud() async {
    await _saveAccount();
    if (!mounted) {
      return;
    }
    await Navigator.of(context).push(MaterialPageRoute<void>(builder: (context) => const CloudBackupPage()));
  }

  Future<void> _run(Future<void> Function() action) async {
    if (_busy) {
      return;
    }
    if (!BackupLock.tryBegin()) {
      showAppNotice(context, '已有备份正在进行', kind: AppNoticeKind.warning);
      return;
    }
    setState(() => _busy = true);
    try {
      await action();
    } on WebDavException catch (error) {
      logWebDav(error);
      if (mounted) {
        showAppNotice(context, error.message, kind: AppNoticeKind.error);
      }
    } on BackupFormatException catch (error) {
      if (mounted) {
        showAppNotice(context, error.message, kind: AppNoticeKind.error);
      }
    } catch (_) {
      if (mounted) {
        showAppNotice(context, 'WebDAV 操作失败，本地数据未更改', kind: AppNoticeKind.error);
      }
    } finally {
      BackupLock.end();
      if (mounted) {
        setState(() => _busy = false);
        unawaited(ref.read(autoBackupProvider.notifier).consider(dirty: true));
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: AppColors.of(context).page,
      appBar: AppBar(backgroundColor: AppColors.of(context).page, elevation: 0, title: const Text('WebDAV 备份')),
      body: _ready
          ? ListView(
              padding: const EdgeInsets.fromLTRB(16, 8, 16, 28),
              children: [
                TextField(controller: _url, decoration: const InputDecoration(hintText: 'https://服务器/目录/')),
                TextField(controller: _user, decoration: const InputDecoration(hintText: '用户名')),
                TextField(
                  controller: _password,
                  obscureText: true,
                  decoration: const InputDecoration(hintText: 'WebDAV 密码'),
                ),
                const SizedBox(height: 12),
                FilledButton(onPressed: _busy ? null : _check, child: const Text('测试连接')),
                const SizedBox(height: 8),
                FilledButton(onPressed: _busy ? null : _upload, child: const Text('上传备份')),
                const SizedBox(height: 8),
                OutlinedButton(onPressed: _busy ? null : _openCloud, child: const Text('管理使用云端备份')),
                const SizedBox(height: 22),
                const _AutoBackupSection(),
              ],
            )
          : const Center(child: CircularProgressIndicator()),
    );
  }
}

class _AutoBackupSection extends ConsumerWidget {
  const _AutoBackupSection();

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final view = ref.watch(autoBackupProvider);
    final colors = AppColors.of(context);
    return Material(
      color: colors.card,
      borderRadius: BorderRadius.circular(20),
      child: Padding(
        padding: const EdgeInsets.fromLTRB(16, 8, 16, 16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            SwitchListTile(
              contentPadding: EdgeInsets.zero,
              title: const Text('自动备份'),
              value: view.enabled,
              onChanged: (value) => ref.read(autoBackupProvider.notifier).setEnabled(value),
            ),
            const Text('应用使用期间自动备份，关闭应用后不保证继续执行。', style: TextStyle(fontSize: 13)),
            const SizedBox(height: 8),
            DropdownButton<int>(
              isExpanded: true,
              value: view.intervalMinutes,
              items: const [
                DropdownMenuItem(value: 15, child: Text('间隔15分钟')),
                DropdownMenuItem(value: 60, child: Text('间隔1小时')),
                DropdownMenuItem(value: 360, child: Text('间隔6小时')),
                DropdownMenuItem(value: 1440, child: Text('间隔24小时')),
              ],
              onChanged: view.enabled
                  ? (value) {
                      if (value != null) {
                        ref.read(autoBackupProvider.notifier).setInterval(value);
                      }
                    }
                  : null,
            ),
            const SizedBox(height: 8),
            DropdownButton<int>(
              isExpanded: true,
              value: view.keep,
              items: const [
                DropdownMenuItem(value: 3, child: Text('最多保留 3 份')),
                DropdownMenuItem(value: 5, child: Text('最多保留 5 份')),
                DropdownMenuItem(value: 10, child: Text('最多保留 10 份')),
                DropdownMenuItem(value: 20, child: Text('最多保留 20 份')),
              ],
              onChanged: (value) {
                if (value != null) {
                  ref.read(autoBackupProvider.notifier).setKeep(value);
                }
              },
            ),
            SwitchListTile(
              contentPadding: EdgeInsets.zero,
              title: const Text('加密自动备份'),
              subtitle: Text(view.encrypt ? '使用保存在本机的备份密码' : '未加密的备份可被能访问云端文件的人读取'),
              value: view.encrypt,
              onChanged: (value) async {
                final controller = ref.read(autoBackupProvider.notifier);
                if (!value) {
                  await controller.disableEncryption();
                  return;
                }
                if (!context.mounted) {
                  return;
                }
                final password = await askConfirmedBackupPassword(context);
                if (password != null) {
                  await controller.enableEncryption(password);
                }
              },
            ),
            if (view.encrypt)
              Align(
                alignment: Alignment.centerLeft,
                child: TextButton(
                  onPressed: () async {
                    final password = await askConfirmedBackupPassword(context);
                    if (password != null) {
                      await ref.read(autoBackupProvider.notifier).enableEncryption(password);
                    }
                  },
                  child: const Text('修改自动备份密码'),
                ),
              ),
            Text(_statusLine(view), style: TextStyle(fontSize: 13, color: colors.muted)),
          ],
        ),
      ),
    );
  }
}

String _statusLine(AutoBackupView view) {
  return switch (view.phase) {
    'running' => '正在备份…',
    'cleanup' => '备份成功，旧文件清理失败',
    'ok' => view.lastSuccess == null ? '已完成' : '上次成功 ${_clock(view.lastSuccess!)}',
    'failed' => view.detail.isEmpty ? '备份失败' : view.detail,
    'needsPassword' => '需要重新设置自动备份密码',
    'auth' => view.detail.isEmpty ? '需要重新检查 WebDAV 账号' : view.detail,
    _ => view.enabled ? '空闲' : '已关闭',
  };
}

String _clock(DateTime time) {
  String two(int value) => value.toString().padLeft(2, '0');
  final local = time.toLocal();
  return '${local.year}-${two(local.month)}-${two(local.day)} ${two(local.hour)}:${two(local.minute)}';
}
