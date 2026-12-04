import 'dart:convert';

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_secure_storage/flutter_secure_storage.dart';
import 'package:habitdone/data/auto_backup.dart';
import 'package:habitdone/data/local_backup.dart';
import 'package:habitdone/data/backup_source.dart';
import 'package:habitdone/data/installation_store.dart';
import 'package:habitdone/data/webdav_client.dart';
import 'package:habitdone/domain/installation_id.dart';
import 'package:habitdone/features/common/app_notice.dart';
import 'package:habitdone/features/settings/backup_flow.dart';
import 'package:habitdone/theme/app_theme.dart';
import 'package:material_ui/material_ui.dart';

const _urlKey = 'webdav_url';
const _userKey = 'webdav_user';
const _passKey = 'webdav_password';

class CloudOtherPage extends ConsumerStatefulWidget {
  const CloudOtherPage({required this.manual, super.key});

  final bool manual;

  @override
  ConsumerState<CloudOtherPage> createState() => _CloudOtherPageState();
}

class _CloudFile {
  const _CloudFile({
    required this.placement,
    required this.title,
    this.directoryId,
  });

  final BackupPlacement placement;
  final String title;
  final String? directoryId;
}

class _CloudOtherPageState extends ConsumerState<CloudOtherPage> {
  final _storage = const FlutterSecureStorage();
  var _loading = true;
  var _busy = false;
  var _request = 0;
  String? _error;
  String? _account;
  List<_CloudFile> _files = const [];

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
    final url = (await _storage.read(key: _urlKey) ?? '').trim();
    final user = await _storage.read(key: _userKey) ?? '';
    final account = '$url\n$user';
    if (!mounted || request != _request) {
      return;
    }
    final same = _account == account && _files.isNotEmpty;
    setState(() {
      _account = account;
      _loading = !same;
      _error = null;
      if (!same) {
        _files = const [];
      }
    });
    try {
      final installationId = await ref.read(installationIdProvider.future);
      final root = await _root();
      final files = <_CloudFile>[];
      if (widget.manual) {
        final split = await loadManualSplit(
          entries: visibleBackupEntries(
            await root.listEntries(createIfMissing: false),
          ),
          currentId: installationId,
          readBody: (name) => _sourceBody(root, name),
        );
        final grouped = <String, List<BackupPlacement>>{};
        for (final file in split.other) {
          final key = file.sourceId ?? '';
          grouped.putIfAbsent(key, () => []).add(file);
        }
        final keys = grouped.keys.toList()..sort();
        for (final key in keys) {
          final title = key.isEmpty
              ? '来源未知'
              : '其他安装 · ${shortInstallationId(key)}';
          for (final file in grouped[key]!) {
            files.add(_CloudFile(placement: file, title: title));
          }
        }
      } else {
        final parent = root.directory(autoBackupDirectory);
        final inventory = readAutoInventory(
          visibleBackupEntries(
            await parent.listEntries(createIfMissing: false),
          ),
          installationId,
        );
        for (final id in inventory.otherIds) {
          final title = '其他安装 · ${shortInstallationId(id)}';
          final entries =
              (await parent.directory(id).listJson(createIfMissing: false))
                  .where((entry) => isStandardBackupName(entry.name));
          for (final entry in entries) {
            files.add(
              _CloudFile(
                placement: BackupPlacement(file: entry),
                title: title,
                directoryId: id,
              ),
            );
          }
        }
        for (final entry in inventory.legacyFiles) {
          files.add(
            _CloudFile(
              placement: BackupPlacement(file: entry),
              title: '旧版备份',
            ),
          );
        }
      }
      if (!mounted || request != _request) {
        return;
      }
      setState(() {
        _files = files;
        _loading = false;
        _error = null;
      });
    } on WebDavException catch (error) {
      logWebDav(error);
      if (mounted && request == _request) {
        setState(() {
          _error = error.message;
          _loading = false;
        });
      }
    } catch (_) {
      if (mounted && request == _request) {
        setState(() {
          _error = '无法读取云端备份';
          _loading = false;
        });
      }
    }
  }

  Future<WebDavClient> _clientFor(_CloudFile file) async {
    final root = await _root();
    if (widget.manual) {
      return root;
    }
    final parent = root.directory(autoBackupDirectory);
    final directoryId = file.directoryId;
    return directoryId == null ? parent : parent.directory(directoryId);
  }

  Future<void> _restore(_CloudFile file) async {
    await _run(() async {
      final bytes = await (await _clientFor(file))
          .get(file.placement.file.name);
      if (!mounted) {
        return;
      }
      await restoreBackupBytes(context, ref, bytes);
    });
  }

  Future<void> _delete(_CloudFile file) async {
    final name = file.placement.file.name;
    final allowed = await showDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text('删除云端备份'),
        content: Text('确定从 WebDAV 删除备份 $name 吗？删除后可能无法恢复。'),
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
      final client = await _clientFor(file);
      await client.delete(name);
      final sidecar = sidecarForDeletion(file.placement);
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
        title: Text(widget.manual ? '其他手动备份' : '其他自动备份'),
      ),
      body: Column(
        children: [
          Expanded(child: _body(colors)),
          Padding(
            padding: const EdgeInsets.fromLTRB(24, 4, 24, 16),
            child: Text(
              '如备份文件已修改名称，可通过「导入导出」手动选择 JSON 文件导入。',
              textAlign: TextAlign.center,
              style: TextStyle(fontSize: 12, height: 1.4, color: colors.muted),
            ),
          ),
        ],
      ),
    );
  }

  Widget _body(AppColors colors) {
    if (_loading && _files.isEmpty) {
      return const Center(child: CircularProgressIndicator());
    }
    if (_error != null && _files.isEmpty) {
      return Center(
        child: Text(_error!, style: TextStyle(color: colors.ink)),
      );
    }
    if (_files.isEmpty) {
      return Center(
        child: Text('没有其他备份', style: TextStyle(color: colors.muted)),
      );
    }
    return ListView(
      padding: const EdgeInsets.fromLTRB(16, 8, 16, 24),
      children: [
        if (_error != null)
          Padding(
            padding: const EdgeInsets.only(bottom: 8),
            child: Text(
              _error!,
              style: TextStyle(fontSize: 13, color: colors.ink),
            ),
          ),
        for (var index = 0; index < _files.length; index++) ...[
          if (index == 0 || _files[index].title != _files[index - 1].title)
            Padding(
              padding: const EdgeInsets.fromLTRB(4, 8, 4, 8),
              child: Text(
                _files[index].title,
                style: TextStyle(fontSize: 13, color: colors.muted),
              ),
            ),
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
                      _files[index].placement.file.name,
                      style: const TextStyle(fontWeight: FontWeight.w600),
                    ),
                    const SizedBox(height: 4),
                    Text(
                      _meta(_files[index].placement.file, _files[index].title),
                      style: TextStyle(fontSize: 12, color: colors.muted),
                    ),
                    Row(
                      mainAxisAlignment: MainAxisAlignment.end,
                      children: [
                        TextButton(
                          onPressed: _busy
                              ? null
                              : () => _restore(_files[index]),
                          child: const Text('恢复'),
                        ),
                        TextButton(
                          onPressed: _busy
                              ? null
                              : () => _delete(_files[index]),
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
      ],
    );
  }
}

String _meta(WebDavEntry file, String kind) {
  final parts = <String>[kind];
  final modified = file.modified;
  if (modified != null) {
    final local = modified.toLocal();
    String two(int value) => value.toString().padLeft(2, '0');
    parts.add(
      '${local.year}-${two(local.month)}-${two(local.day)} ${two(local.hour)}:${two(local.minute)}',
    );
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
