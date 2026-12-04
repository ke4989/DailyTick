import 'dart:convert';
import 'dart:typed_data';

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:habitdone/data/backup_crypto.dart';
import 'package:habitdone/data/backup_merge.dart';
import 'package:habitdone/data/local_backup.dart';
import 'package:habitdone/data/device_timezone.dart';
import 'package:habitdone/features/common/app_notice.dart';
import 'package:habitdone/features/detail/habit_detail_page.dart';
import 'package:habitdone/features/home/home_controller.dart';
import 'package:habitdone/features/settings/import_preview_page.dart';
import 'package:habitdone/features/settings/original_import_page.dart';
import 'package:habitdone/theme/app_theme.dart';
import 'package:material_ui/material_ui.dart';

class ExportChoice {
  const ExportChoice({required this.password});

  final String? password;
}

Future<ExportChoice?> askExportChoice(BuildContext context) {
  return showModalBottomSheet<ExportChoice>(
    context: context,
    isScrollControlled: true,
    backgroundColor: AppColors.of(context).card,
    builder: (context) => const _ExportSheet(),
  );
}

Future<String?> askConfirmedBackupPassword(BuildContext context) {
  return showModalBottomSheet<String>(
    context: context,
    isScrollControlled: true,
    backgroundColor: AppColors.of(context).card,
    builder: (context) => const _ConfirmPasswordSheet(),
  );
}

Future<String?> askBackupPassword(BuildContext context) {
  return showModalBottomSheet<String>(
    context: context,
    isScrollControlled: true,
    backgroundColor: AppColors.of(context).card,
    builder: (context) => const _PasswordSheet(),
  );
}

Future<void> restoreDecodedBackup(
  BuildContext context,
  WidgetRef ref,
  LocalBackup backup, {
  List<String> warnings = const [],
}) async {
  final analysis = await runBusy(context, '正在验证备份…', () {
    return ref.read(habitRepositoryProvider).analyzeBackup(backup);
  });
  if (!context.mounted) {
    return;
  }
  final selection = await Navigator.of(context).push<ImportSelection>(
    MaterialPageRoute<ImportSelection>(
      builder: (context) => ImportPreviewPage(analysis: analysis, warnings: warnings),
    ),
  );
  if (selection == null || !context.mounted) {
    return;
  }
  await _applySelection(context, ref, analysis, selection);
}

Future<void> restoreOriginalBackupBytes(BuildContext context, WidgetRef ref, Uint8List bytes) async {
  final deviceZone = await readDeviceImportTimeZone();
  if (!context.mounted) return;
  final result = await Navigator.of(context).push<OriginalImportSelection>(
    MaterialPageRoute(
      builder: (context) => OriginalImportPage(bytes: bytes, deviceTimeZone: deviceZone),
    ),
  );
  if (result == null || !context.mounted) return;
  await _applySelection(context, ref, result.analysis, result.selection);
}

Future<void> _applySelection(
  BuildContext context,
  WidgetRef ref,
  ImportAnalysis analysis,
  ImportSelection selection,
) async {
  final plan = buildImportPlan(analysis, selection.decisions);
  if (!plan.writes) {
    final same = analysis.duplicates.isEmpty ? '' : '相同记录 ${analysis.duplicates.length} 条已跳过。';
    showAppNotice(
      context,
      plan.notesKeptLocal == 0 ? '没有需要写入的新记录。$same' : '没有写入新记录。有 ${plan.notesKeptLocal} 天的备份小记未导入。$same',
    );
    return;
  }
  try {
    await runBusy(context, '正在恢复数据…', () {
      return ref.read(habitRepositoryProvider).applyImportPlan(plan, backup: analysis.backup, stamp: selection.stamp);
    });
  } on ImportChanged {
    if (context.mounted) {
      showAppNotice(context, '本地数据已变化，请重新确认', kind: AppNoticeKind.warning);
    }
    return;
  }
  ref.invalidate(homeHabitsProvider);
  ref.invalidate(categoriesProvider);
  ref.invalidate(habitNotesProvider);
  if (!context.mounted) {
    return;
  }
  final kept = plan.notesKeptLocal == 0 ? '' : '有 ${plan.notesKeptLocal} 天的备份小记未导入。';
  showAppNotice(
    context,
    '已新建 ${plan.freshHabits + plan.copiedHabits} 个习惯，合并 ${plan.mergedHabits} 个。'
    '新增 ${plan.insertedChecks} 天打卡，更新 ${plan.raisedChecks} 天。$kept',
    kind: AppNoticeKind.success,
  );
}

Future<void> restoreBackupBytes(BuildContext context, WidgetRef ref, List<int> bytes) async {
  final text = utf8.decode(bytes);
  try {
    final backup = await runBusy(context, '正在解密…', () => openBackup(text));
    if (!context.mounted) {
      return;
    }
    await restoreDecodedBackup(context, ref, backup);
  } on BackupNeedsPassword {
    if (!context.mounted) {
      return;
    }
    final password = await askBackupPassword(context);
    if (password == null || !context.mounted) {
      return;
    }
    final backup = await runBusy(context, '正在解密…', () => openBackup(text, password: password));
    if (!context.mounted) {
      return;
    }
    await restoreDecodedBackup(context, ref, backup);
  }
}

class _ExportSheet extends StatefulWidget {
  const _ExportSheet();

  @override
  State<_ExportSheet> createState() => _ExportSheetState();
}

class _ExportSheetState extends State<_ExportSheet> {
  bool _protect = false;
  final _password = TextEditingController();
  final _again = TextEditingController();

  @override
  void dispose() {
    _password.dispose();
    _again.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final bottom = MediaQuery.viewInsetsOf(context).bottom;
    return Padding(
      padding: EdgeInsets.fromLTRB(20, 16, 20, 16 + bottom),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          const Text('导出备份', style: TextStyle(fontSize: 18, fontWeight: FontWeight.w700)),
          SwitchListTile(
            contentPadding: EdgeInsets.zero,
            title: const Text('使用密码保护'),
            value: _protect,
            onChanged: (value) => setState(() => _protect = value),
          ),
          if (_protect) ...[
            _SecretField(controller: _password, hint: '密码'),
            _SecretField(controller: _again, hint: '再输入一次'),
            const SizedBox(height: 8),
            const Text('忘记密码后无法打开这份备份。', style: TextStyle(fontSize: 13, color: Color(0xFF8E8E93))),
          ],
          if (!_protect) const Text('明文备份包含习惯、打卡和小记。请保存到可信位置；本地数据库加密不会保护这份文件。', style: TextStyle(fontSize: 13)),
          const SizedBox(height: 12),
          FilledButton(
            onPressed: () {
              if (!_protect) {
                Navigator.pop(context, const ExportChoice(password: null));
                return;
              }
              final password = _password.text;
              if (password.length < 6 || password != _again.text) {
                showAppNotice(context, password.length < 6 ? '密码至少 6 个字符' : '两次密码不一致', kind: AppNoticeKind.warning);
                return;
              }
              Navigator.pop(context, ExportChoice(password: password));
            },
            child: const Text('继续'),
          ),
        ],
      ),
    );
  }
}

class _ConfirmPasswordSheet extends StatefulWidget {
  const _ConfirmPasswordSheet();

  @override
  State<_ConfirmPasswordSheet> createState() => _ConfirmPasswordSheetState();
}

class _ConfirmPasswordSheetState extends State<_ConfirmPasswordSheet> {
  final _password = TextEditingController();
  final _again = TextEditingController();

  @override
  void dispose() {
    _password.dispose();
    _again.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final bottom = MediaQuery.viewInsetsOf(context).bottom;
    return Padding(
      padding: EdgeInsets.fromLTRB(20, 16, 20, 16 + bottom),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          const Text('自动备份密码', style: TextStyle(fontSize: 18, fontWeight: FontWeight.w700)),
          const SizedBox(height: 8),
          const Text('密码会保存在这台设备的安全存储里，只用于以后的自动备份。卸载或系统密钥失效后可能需要重新设置。旧备份不会被改写。', style: TextStyle(fontSize: 13)),
          const SizedBox(height: 12),
          _SecretField(controller: _password, hint: '密码'),
          _SecretField(controller: _again, hint: '再输入一次'),
          const SizedBox(height: 12),
          FilledButton(
            onPressed: () {
              final password = _password.text;
              if (password.length < 6 || password != _again.text) {
                showAppNotice(context, password.length < 6 ? '密码至少 6 个字符' : '两次密码不一致', kind: AppNoticeKind.warning);
                return;
              }
              Navigator.pop(context, password);
            },
            child: const Text('保存'),
          ),
        ],
      ),
    );
  }
}

class _PasswordSheet extends StatefulWidget {
  const _PasswordSheet();

  @override
  State<_PasswordSheet> createState() => _PasswordSheetState();
}

class _PasswordSheetState extends State<_PasswordSheet> {
  final _password = TextEditingController();

  @override
  void dispose() {
    _password.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final bottom = MediaQuery.viewInsetsOf(context).bottom;
    return Padding(
      padding: EdgeInsets.fromLTRB(20, 16, 20, 16 + bottom),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          const Text('输入备份密码', style: TextStyle(fontSize: 18, fontWeight: FontWeight.w700)),
          const SizedBox(height: 12),
          _SecretField(controller: _password, hint: '密码'),
          const SizedBox(height: 12),
          FilledButton(onPressed: () => Navigator.pop(context, _password.text), child: const Text('打开')),
        ],
      ),
    );
  }
}

class _SecretField extends StatefulWidget {
  const _SecretField({required this.controller, required this.hint});

  final TextEditingController controller;
  final String hint;

  @override
  State<_SecretField> createState() => _SecretFieldState();
}

class _SecretFieldState extends State<_SecretField> {
  bool _show = false;

  @override
  Widget build(BuildContext context) {
    return TextField(
      controller: widget.controller,
      obscureText: !_show,
      keyboardType: TextInputType.visiblePassword,
      autocorrect: false,
      enableSuggestions: false,
      autofillHints: const [AutofillHints.password],
      decoration: InputDecoration(
        hintText: widget.hint,
        suffixIcon: IconButton(
          onPressed: () => setState(() => _show = !_show),
          icon: Icon(_show ? Icons.visibility_off : Icons.visibility),
        ),
      ),
    );
  }
}

Future<T> runBusy<T>(BuildContext context, String label, Future<T> Function() action) async {
  final navigator = Navigator.of(context, rootNavigator: true);
  showDialog<void>(
    context: context,
    barrierDismissible: false,
    builder: (context) => PopScope(
      canPop: false,
      child: Center(
        child: Material(
          color: AppColors.of(context).card,
          borderRadius: BorderRadius.circular(20),
          child: Padding(
            padding: const EdgeInsets.symmetric(horizontal: 28, vertical: 22),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [const CircularProgressIndicator(), const SizedBox(height: 12), Text(label)],
            ),
          ),
        ),
      ),
    ),
  );
  await WidgetsBinding.instance.endOfFrame;
  try {
    return await action();
  } finally {
    if (navigator.canPop()) {
      navigator.pop();
    }
  }
}
