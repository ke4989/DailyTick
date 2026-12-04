import 'dart:convert';
import 'dart:typed_data';

import 'package:file_picker/file_picker.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:habitdone/data/backup_crypto.dart';
import 'package:habitdone/data/local_backup.dart';
import 'package:habitdone/data/original_backup_crypto.dart';
import 'package:habitdone/features/common/app_notice.dart';
import 'package:habitdone/features/home/home_controller.dart';
import 'package:habitdone/features/settings/archive_page.dart';
import 'package:habitdone/features/settings/backup_flow.dart';
import 'package:habitdone/features/settings/category_page.dart';
import 'package:habitdone/features/settings/device_page.dart';
import 'package:habitdone/features/settings/encryption_page.dart';
import 'package:habitdone/features/settings/diagnosis_page.dart';
import 'package:habitdone/features/settings/personalization_page.dart';
import 'package:habitdone/features/settings/preferences_page.dart';
import 'package:habitdone/features/notes/notes_page.dart';
import 'package:habitdone/features/settings/webdav_page.dart';
import 'package:habitdone/theme/app_theme.dart';
import 'package:material_ui/material_ui.dart';

List<SettingsEntry> settingsFeatureEntries() => const [
  SettingsEntry(Icons.inventory_2_outlined, '习惯归档', ArchivePage()),
  SettingsEntry(Icons.grid_view_outlined, '个性化', PersonalizationPage()),
  SettingsEntry(Icons.tune, '偏好设置', PreferencesPage()),
  SettingsEntry(Icons.lock_outline, '数据加密', EncryptionPage()),
  SettingsEntry(Icons.category_outlined, '分类管理', CategoryPage()),
  SettingsEntry(Icons.edit_note_outlined, '小记汇总', NotesPage()),
];

class SettingsPage extends ConsumerStatefulWidget {
  const SettingsPage({super.key});

  @override
  ConsumerState<SettingsPage> createState() => _SettingsPageState();
}

class _SettingsPageState extends ConsumerState<SettingsPage> {
  final _names = BackupNameSequence();

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: AppColors.of(context).page,
      appBar: AppBar(
        backgroundColor: AppColors.of(context).page,
        elevation: 0,
        title: const Text('设置'),
      ),
      body: ListView(
        padding: const EdgeInsets.fromLTRB(16, 8, 16, 28),
        children: [
          _GridCard(title: '功能', items: [...settingsFeatureEntries()]),
          _GridCard(
            title: '备份与恢复',
            items: [
              SettingsEntry(Icons.cloud_outlined, 'WebDAV', const WebDavPage()),
              SettingsEntry(
                Icons.swap_horiz,
                '导入导出',
                null,
                onTap: _openTransfer,
              ),
            ],
          ),
          _GridCard(
            title: '其他',
            items: [
              SettingsEntry(Icons.info_outline, '关于', const DevicePage()),
              SettingsEntry(
                Icons.build_outlined,
                '异常修复',
                const DiagnosisPage(),
              ),
            ],
          ),
        ],
      ),
    );
  }

  void _openTransfer() {
    showModalBottomSheet<void>(
      context: context,
      backgroundColor: AppColors.of(context).card,
      builder: (context) => Padding(
        padding: const EdgeInsets.fromLTRB(8, 8, 8, 16),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            ListTile(
              title: const Text('导出备份'),
              onTap: () {
                Navigator.pop(context);
                _export();
              },
            ),
            ListTile(
              title: const Text('从备份恢复'),
              onTap: () {
                Navigator.pop(context);
                _import();
              },
            ),
            ListTile(
              title: const Text('从原应用导入'),
              onTap: () {
                Navigator.pop(context);
                _importOriginal();
              },
            ),
          ],
        ),
      ),
    );
  }

  Future<void> _importOriginal() async {
    try {
      final files = await FilePicker.pickFiles(
        dialogTitle: '选择原应用 .hd 备份',
        type: FileType.custom,
        allowedExtensions: const ['hd'],
      );
      if (files.isEmpty || !mounted) return;
      final length = await files.single.length();
      if (length != null && length > originalArchiveLimit) {
        throw const BackupFormatException('原应用备份超过 64 MB');
      }
      if (!mounted) return;
      final bytes = await files.single.readAsBytes();
      if (!mounted) return;
      await restoreOriginalBackupBytes(context, ref, bytes);
    } on BackupFormatException catch (e) {
      if (mounted) showAppNotice(context, e.message, kind: AppNoticeKind.error);
    } catch (_) {
      if (mounted) showAppNotice(context, '原应用导入失败', kind: AppNoticeKind.error);
    }
  }

  Future<void> _export() async {
    final choice = await askExportChoice(context);
    if (choice == null || !mounted) {
      return;
    }
    final moment = DateTime.now();
    final fileName = _names.next(moment);
    try {
      final plain = await ref.read(habitRepositoryProvider).exportBackup();
      if (!mounted) {
        return;
      }
      final payload = choice.password == null
          ? plain
          : await runBusy(
              context,
              '正在加密…',
              () => sealBackup(plain, choice.password!),
            );
      if (!mounted) {
        return;
      }
      final saved = await FilePicker.saveFile(
        dialogTitle: '导出备份',
        fileName: fileName,
        bytes: Uint8List.fromList(utf8.encode(payload)),
        mimeType: 'application/json',
      );
      if (saved == null || !mounted) {
        return;
      }
      _names.commit(moment);
      showAppNotice(context, '已导出', kind: AppNoticeKind.success);
    } catch (_) {
      if (mounted) {
        showAppNotice(context, '导出失败', kind: AppNoticeKind.error);
      }
    }
  }

  Future<void> _import() async {
    try {
      final picked = await FilePicker.pickFiles(
        dialogTitle: '选择备份',
        type: FileType.custom,
        allowedExtensions: const ['json'],
      );
      if (picked.isEmpty || !mounted) {
        return;
      }
      final bytes = await picked.single.readAsBytes();
      if (!mounted) {
        return;
      }
      await restoreBackupBytes(context, ref, bytes);
    } on BackupFormatException catch (error) {
      if (mounted) {
        showAppNotice(context, error.message, kind: AppNoticeKind.error);
      }
    } catch (_) {
      if (mounted) {
        showAppNotice(context, '恢复失败，现有数据未更改', kind: AppNoticeKind.error);
      }
    }
  }
}

class SettingsEntry {
  const SettingsEntry(this.icon, this.label, this.page, {this.onTap});

  final IconData icon;
  final String label;
  final Widget? page;
  final VoidCallback? onTap;
}

class _GridCard extends StatelessWidget {
  const _GridCard({required this.title, required this.items});

  final String title;
  final List<SettingsEntry> items;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 14),
      child: Material(
        color: AppColors.of(context).card,
        borderRadius: BorderRadius.circular(24),
        child: Padding(
          padding: const EdgeInsets.fromLTRB(8, 16, 8, 8),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Padding(
                padding: const EdgeInsets.only(left: 12, bottom: 8),
                child: Text(
                  title,
                  style: const TextStyle(
                    fontSize: 18,
                    fontWeight: FontWeight.w700,
                  ),
                ),
              ),
              GridView.count(
                crossAxisCount: 3,
                shrinkWrap: true,
                physics: const NeverScrollableScrollPhysics(),
                childAspectRatio: 1.35,
                children: [
                  for (final item in items)
                    InkWell(
                      onTap:
                          item.onTap ??
                          () => Navigator.of(context).push(
                            MaterialPageRoute<void>(
                              builder: (context) => item.page!,
                            ),
                          ),
                      borderRadius: BorderRadius.circular(16),
                      child: Column(
                        mainAxisAlignment: MainAxisAlignment.center,
                        children: [
                          Icon(
                            item.icon,
                            size: 26,
                            color: AppColors.of(context).ink,
                          ),
                          const SizedBox(height: 8),
                          Text(
                            item.label,
                            textAlign: TextAlign.center,
                            style: const TextStyle(fontSize: 13),
                          ),
                        ],
                      ),
                    ),
                ],
              ),
            ],
          ),
        ),
      ),
    );
  }
}
