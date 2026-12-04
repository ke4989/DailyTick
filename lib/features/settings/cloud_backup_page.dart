import 'dart:convert';

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_secure_storage/flutter_secure_storage.dart';
import 'package:habitdone/data/auto_backup.dart';
import 'package:habitdone/data/backup_source.dart';
import 'package:habitdone/data/installation_store.dart';
import 'package:habitdone/data/local_backup.dart';
import 'package:habitdone/data/webdav_client.dart';
import 'package:habitdone/features/settings/cloud_other_page.dart';
import 'package:habitdone/features/common/app_notice.dart';
import 'package:habitdone/features/settings/backup_flow.dart';
import 'package:habitdone/theme/app_theme.dart';
import 'package:material_ui/material_ui.dart';

const _urlKey = 'webdav_url';
const _userKey = 'webdav_user';
const _passKey = 'webdav_password';

class CloudBackupPage extends ConsumerStatefulWidget {
  const CloudBackupPage({super.key});

  @override
  ConsumerState<CloudBackupPage> createState() => _CloudBackupPageState();
}

class _CloudBackupPageState extends ConsumerState<CloudBackupPage> {
  final _storage = const FlutterSecureStorage();
  var _manual = true;
  var _busy = false;
  var _refreshing = false;
  var _request = 0;
  String? _installationId;
  CloudDirectoryView _view = const CloudDirectoryView();

  @override
  void initState() {
    super.initState();
    _load();
  }

  Future<WebDavClient> _root() async {
    return WebDavClient(
      baseUrl: await _storage.read(key: _urlKey) ?? '',
      username: await _storage.read(key: _userKey) ?? '',
      password: await _storage.read(key: _passKey) ?? '',
      send: sendWebDav,
    );
  }

  Future<String?> _sourceBody(WebDavClient client, String name) async {
    return utf8.decode(await client.get(name));
  }

  Future<void> _load() async {
    final request = ++_request;
    final manual = _manual;
    final url = (await _storage.read(key: _urlKey) ?? '').trim();
    final user = await _storage.read(key: _userKey) ?? '';
    if (!mounted || request != _request) {
      return;
    }
    final pending = beginCloudLoad(
      _view,
      account: '$url\n$user',
      manual: manual,
    );
    setState(() {
      _view = pending;
      _refreshing = pending.confirmed;
    });
    try {
      final installationId = await ref.read(installationIdProvider.future);
      final root = await _root();
      final List<BackupPlacement> files;
      if (manual) {
        final entries = visibleBackupEntries(await root.listEntries());
        final split = await loadManualSplit(
          entries: entries,
          currentId: installationId,
          readBody: (name) => _sourceBody(root, name),
        );
        files = split.current;
      } else {
        final entries =
            (await root
                    .directory(autoBackupDirectory)
                    .directory(installationId)
                    .listJson(createIfMissing: false))
                .where((entry) => isStandardBackupName(entry.name))
                .toList();
        files = [for (final entry in entries) BackupPlacement(file: entry)];
      }
      if (!mounted || request != _request) {
        return;
      }
      setState(() {
        _installationId = installationId;
        _view = finishCloudLoad(pending, files);
        _refreshing = false;
      });
    } on WebDavException catch (error) {
      logWebDav(error);
      if (mounted && request == _request) {
        setState(() {
          _view = failCloudLoad(pending, error.message);
          _refreshing = false;
        });
      }
    } catch (_) {
      if (mounted && request == _request) {
        setState(() {
          _view = failCloudLoad(pending, '无法读取云端备份');
          _refreshing = false;
        });
      }
    }
  }

  Future<void> _restore(BackupPlacement file) async {
    await _run(() async {
      final bytes = await (await _currentClient()).get(file.file.name);
      if (!mounted) {
        return;
      }
      await restoreBackupBytes(context, ref, bytes);
    });
  }

  Future<WebDavClient> _currentClient() async {
    final root = await _root();
    final String installationId =
        _installationId ?? await ref.read(installationIdProvider.future);
    if (_manual) {
      return root;
    }
    return root.directory(autoBackupDirectory).directory(installationId);
  }

  Future<void> _delete(BackupPlacement file) async {
    final allowed = await showDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text('删除云端备份'),
        content: Text('确定从 WebDAV 删除备份 ${file.file.name} 吗？删除后可能无法恢复。'),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context, false),
            child: const Text('取消'),
          ),
          FilledButton(
            onPressed: () => Navigator.pop(context, true),
            child: const Text('删除'),
          ),
        ],
      ),
    );
    if (allowed != true || !mounted) {
      return;
    }
    await _run(() async {
      final client = await _currentClient();
      await client.delete(file.file.name);
      final sidecar = sidecarForDeletion(file);
      var sourceLeft = false;
      if (sidecar != null) {
        try {
          await client.delete(sidecar);
        } on WebDavException {
          sourceLeft = true;
        }
      }
      if (mounted) {
        showAppNotice(
          context,
          manualDeleteNotice(sourceLeft: sourceLeft),
          kind: AppNoticeKind.success,
        );
      }
    });
    if (mounted) {
      await _load();
    }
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
        showAppNotice(context, '操作失败，本地数据未更改', kind: AppNoticeKind.error);
      }
    } finally {
      BackupLock.end();
      if (mounted) {
        setState(() => _busy = false);
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    final colors = AppColors.of(context);
    return Scaffold(
      backgroundColor: colors.page,
      appBar: AppBar(
        backgroundColor: colors.page,
        elevation: 0,
        title: const Text('管理使用云端备份'),
      ),
      body: Column(
        children: [
          Padding(
            padding: const EdgeInsets.fromLTRB(16, 8, 16, 8),
            child: SegmentedButton<bool>(
              segments: const [
                ButtonSegment(value: true, label: Text('手动备份')),
                ButtonSegment(value: false, label: Text('自动备份')),
              ],
              selected: {_manual},
              onSelectionChanged: _busy
                  ? null
                  : (value) {
                      setState(() => _manual = value.single);
                      _load();
                    },
            ),
          ),
          Expanded(child: _body(colors)),
          if (_view.confirmed)
            TextButton(
              onPressed: _busy
                  ? null
                  : () async {
                      await Navigator.of(context).push(
                        MaterialPageRoute<void>(
                          builder: (context) => CloudOtherPage(manual: _manual),
                        ),
                      );
                      if (mounted) {
                        await _load();
                      }
                    },
              child: Row(
                mainAxisSize: MainAxisSize.min,
                children: [
                  Text(
                    '查看其他设备的备份',
                    style: TextStyle(fontSize: 13, color: colors.muted),
                  ),
                  Icon(Icons.chevron_right, size: 16, color: colors.muted),
                ],
              ),
            ),
        ],
      ),
    );
  }

  Widget _body(AppColors colors) {
    final view = _view;
    if (!view.confirmed && view.error == null) {
      return const Center(child: CircularProgressIndicator());
    }
    if (view.error != null && view.files.isEmpty) {
      return Center(
        child: Text(view.error!, style: TextStyle(color: colors.ink)),
      );
    }
    if (view.showEmpty) {
      return Center(
        child: Text('没有备份', style: TextStyle(color: colors.muted)),
      );
    }
    return ListView(
      padding: const EdgeInsets.fromLTRB(16, 0, 16, 24),
      children: [
        if (_refreshing) const LinearProgressIndicator(minHeight: 2),
        if (view.error != null)
          Padding(
            padding: const EdgeInsets.only(bottom: 8),
            child: Text(
              view.error!,
              style: TextStyle(fontSize: 13, color: colors.ink),
            ),
          ),
        for (final file in view.files)
          Padding(
            padding: const EdgeInsets.only(bottom: 10),
            child: Material(
              color: colors.card,
              borderRadius: BorderRadius.circular(16),
              child: Padding(
                padding: const EdgeInsets.fromLTRB(14, 12, 8, 8),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      file.file.name,
                      style: const TextStyle(fontWeight: FontWeight.w600),
                    ),
                    const SizedBox(height: 4),
                    Text(
                      _meta(file.file, _manual ? '手动备份' : '当前设备'),
                      style: TextStyle(fontSize: 12, color: colors.muted),
                    ),
                    Row(
                      mainAxisAlignment: MainAxisAlignment.end,
                      children: [
                        TextButton(
                          onPressed: _busy ? null : () => _restore(file),
                          child: const Text('恢复'),
                        ),
                        TextButton(
                          onPressed: _busy ? null : () => _delete(file),
                          child: const Text('删除'),
                        ),
                      ],
                    ),
                  ],
                ),
              ),
            ),
          ),
      ],
    );
  }
}

String _meta(WebDavEntry file, String kind) {
  final parts = <String>[kind];
  final modified = file.modified;
  if (modified != null) {
    parts.add(_clock(modified));
  }
  final size = file.size;
  if (size != null) {
    parts.add(
      size < 1024
          ? '$size B'
          : '${(size / 1024).toStringAsFixed(size < 10240 ? 1 : 0)} KB',
    );
  }
  return parts.join(' · ');
}

String _clock(DateTime time) {
  String two(int value) => value.toString().padLeft(2, '0');
  final local = time.toLocal();
  return '${local.year}-${two(local.month)}-${two(local.day)} ${two(local.hour)}:${two(local.minute)}';
}
