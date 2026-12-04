import 'dart:typed_data';

import 'package:file_picker/file_picker.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:habitdone/features/common/app_notice.dart';
import 'package:habitdone/data/database_cipher.dart';
import 'package:habitdone/data/database_recovery_bundle.dart';
import 'package:habitdone/data/database_encryption.dart';
import 'package:habitdone/data/database_key.dart';
import 'package:habitdone/data/database_runtime.dart';
import 'package:habitdone/features/home/home_controller.dart';
import 'package:habitdone/features/settings/encryption_controller.dart';
import 'package:habitdone/theme/app_theme.dart';
import 'package:material_ui/material_ui.dart';

String encryptionFailure(Object error) => switch (error) {
  DatabasePasswordRejected() => '恢复密码不正确。',
  DatabaseFileMissing() => '数据库文件缺失。恢复密码不能找回已丢失的文件，请保留现有文件并使用备份恢复。',
  DatabaseCipherMissing() => '本版本缺少加密数据库引擎，已停止打开数据。',
  DatabaseRecoveryRequired() => '设备密钥不可用，请输入恢复密码。',
  DatabaseUnreadable() ||
  FormatException() => '数据库或恢复记录无法验证。请保留现有文件，恢复密码不能修复损坏的数据。',
  _ => '操作未完成。请重试；应用会先核对现有数据库，不会新建空库替代它。',
};

class DatabaseRecoveryPage extends ConsumerStatefulWidget {
  const DatabaseRecoveryPage({super.key});
  @override
  ConsumerState<DatabaseRecoveryPage> createState() =>
      _DatabaseRecoveryPageState();
}

class _DatabaseRecoveryPageState extends ConsumerState<DatabaseRecoveryPage> {
  final _password = TextEditingController();
  bool _busy = false;
  String? _error;
  @override
  void dispose() {
    _password.dispose();
    super.dispose();
  }

  Future<void> _retry({bool recover = false}) async {
    setState(() {
      _busy = true;
      _error = null;
    });
    try {
      if (recover) {
        await ref.read(localDatabaseRuntimeProvider).recover(_password.text);
      }
      ref.invalidate(encryptionGateProvider);
      await ref.read(encryptionGateProvider.future);
    } catch (error) {
      if (mounted) setState(() => _error = encryptionFailure(error));
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final runtime = ref.watch(localDatabaseRuntimeProvider);
    final colors = AppColors.of(context);
    return Scaffold(
      backgroundColor: colors.page,
      appBar: AppBar(backgroundColor: colors.page, title: const Text('恢复数据')),
      body: ListView(
        padding: const EdgeInsets.all(24),
        children: [
          Text(
            _error ??
                encryptionFailure(
                  runtime.problem ?? const DatabaseRecoveryRequired(),
                ),
          ),
          const SizedBox(height: 16),
          RecoveryPasswordField(controller: _password, enabled: !_busy),
          const SizedBox(height: 8),
          const Text('设备密钥失效和数据库损坏不是同一件事。密码只能解开仍在的加密文件，不能找回丢失或损坏的内容。'),
          const SizedBox(height: 16),
          FilledButton(
            onPressed: _busy ? null : () => _retry(recover: true),
            child: const Text('恢复自动解锁'),
          ),
          TextButton(
            onPressed: _busy ? null : _retry,
            child: const Text('重试设备解锁'),
          ),
          TextButton(
            onPressed: _busy
                ? null
                : () => saveRecoveryBundle(
                    context,
                    ref.read(localDatabaseRuntimeProvider),
                  ),
            child: const Text('导出恢复包'),
          ),
          if (_busy) const Center(child: CircularProgressIndicator()),
        ],
      ),
    );
  }
}

class EncryptionPage extends ConsumerStatefulWidget {
  const EncryptionPage({super.key});
  @override
  ConsumerState<EncryptionPage> createState() => _EncryptionPageState();
}

class _EncryptionPageState extends ConsumerState<EncryptionPage> {
  bool _busy = false;
  String? _error;

  Future<void> _toggle(bool value) async {
    final password = await _passwordDialog(
      title: value ? '设置恢复密码' : '关闭数据加密',
      confirm: value,
      detail: value
          ? '至少 6 个字符。6 到 7 位更容易被离线猜测，建议使用更长的密码。请保存恢复密码；设备密钥失效后需要它。转换期间会暂停数据库读写。'
          : '数据库将转换为明文。请输入当前恢复密码确认。',
    );
    if (password == null) return;
    await _perform(
      () => ref
          .read(localDatabaseRuntimeProvider)
          .convert(enabled: value, password: password),
    );
  }

  Future<void> _perform(Future<void> Function() action) async {
    setState(() {
      _busy = true;
      _error = null;
    });
    try {
      await action();
      await ref.read(databaseProvider).customSelect('SELECT 1').get();
    } catch (error) {
      if (mounted) setState(() => _error = encryptionFailure(error));
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  Future<void> _change() async {
    final current = await _passwordDialog(title: '当前恢复密码');
    if (current == null || !mounted) return;
    final next = await _passwordDialog(
      title: '新的恢复密码',
      confirm: true,
      detail: '至少 6 个字符。新密码只保护之后导出的恢复包；已经保存的旧恢复包仍使用旧密码。数据库密钥本身不会更换。',
    );
    if (next == null) return;
    await _perform(
      () =>
          ref.read(localDatabaseRuntimeProvider).changePassword(current, next),
    );
    if (mounted && _error == null) {
      ScaffoldMessenger.of(context)
          .showSnackBar(const SnackBar(content: Text('恢复密码已更换')));
    }
  }

  Future<String?> _passwordDialog({
    required String title,
    bool confirm = false,
    String? detail,
  }) => showDialog<String>(
    context: context,
    builder: (_) =>
        _RecoveryPasswordDialog(title: title, confirm: confirm, detail: detail),
  );

  @override
  Widget build(BuildContext context) {
    final colors = AppColors.of(context);
    final runtime = ref.watch(localDatabaseRuntimeProvider);
    final mode = ref.watch(databaseModeProvider).value ?? runtime.mode;
    final migrating = _busy || mode == DatabaseMode.migrating;
    final enabled = mode == DatabaseMode.encrypted;
    final label = switch (mode) {
      DatabaseMode.opening => '正在核对',
      DatabaseMode.plaintext => '未加密',
      DatabaseMode.encrypted => '已加密',
      DatabaseMode.migrating => '正在迁移，请稍候',
      DatabaseMode.recovery => '需要恢复',
      DatabaseMode.failed => '数据未能打开',
    };
    return PopScope(
      canPop: !migrating,
      child: Scaffold(
        backgroundColor: colors.page,
        appBar: AppBar(
          backgroundColor: colors.page,
          elevation: 0,
          title: const Text('数据加密'),
        ),
        body: ListView(
          padding: const EdgeInsets.fromLTRB(16, 8, 16, 28),
          children: [
            Material(
              color: colors.card,
              borderRadius: BorderRadius.circular(24),
              child: Column(
                children: [
                  SwitchListTile(
                    title: const Text('加密本地数据库'),
                    subtitle: Text(label),
                    value: enabled,
                    onChanged:
                        migrating ||
                            !const {
                              DatabaseMode.plaintext,
                              DatabaseMode.encrypted,
                            }.contains(mode)
                        ? null
                        : _toggle,
                  ),
                  if (enabled)
                    ListTile(
                      title: const Text('更换恢复密码'),
                      onTap: migrating ? null : _change,
                    ),
                  if (enabled ||
                      mode == DatabaseMode.recovery ||
                      mode == DatabaseMode.failed)
                    ListTile(
                      title: const Text('导出恢复包'),
                      subtitle: const Text('不是明文 JSON。未能解锁时，包内可能仍有明文数据库文件。'),
                      onTap: migrating
                          ? null
                          : () => saveRecoveryBundle(context, runtime),
                    ),
                  if (mode == DatabaseMode.recovery ||
                      mode == DatabaseMode.failed)
                    ListTile(
                      title: const Text('恢复数据'),
                      onTap: () => Navigator.push(
                        context,
                        MaterialPageRoute<void>(
                          builder: (_) => const DatabaseRecoveryPage(),
                        ),
                      ),
                    ),
                ],
              ),
            ),
            Padding(
              padding: const EdgeInsets.fromLTRB(12, 16, 12, 0),
              child: Text(
                '日常打开和桌面打卡自动解锁。恢复密码只用于找回数据库密钥，不能修复损坏或丢失的文件。\n'
                '备份密码独立设置；明文 JSON 导出仍可使用。\n'
                '已解锁时，恢复包包含加密数据库和密码包装。未能解锁时，它会原样保存现有文件，其中可能仍有明文数据库。桌面已显示的内容不在数据库加密范围内。',
                style: TextStyle(
                  fontSize: 13,
                  height: 1.5,
                  color: colors.muted,
                ),
              ),
            ),
            if (_error != null)
              Padding(
                padding: const EdgeInsets.all(12),
                child: Text('操作未完成。$_error 当前状态：$label'),
              ),
            if (migrating)
              const Padding(
                padding: EdgeInsets.all(24),
                child: Center(child: CircularProgressIndicator()),
              ),
          ],
        ),
      ),
    );
  }
}

class _RecoveryPasswordDialog extends StatefulWidget {
  const _RecoveryPasswordDialog({
    required this.title,
    required this.confirm,
    this.detail,
  });
  final String title;
  final bool confirm;
  final String? detail;
  @override
  State<_RecoveryPasswordDialog> createState() =>
      _RecoveryPasswordDialogState();
}

class _RecoveryPasswordDialogState extends State<_RecoveryPasswordDialog> {
  final first = TextEditingController();
  final second = TextEditingController();
  String? error;
  @override
  void dispose() {
    first.dispose();
    second.dispose();
    super.dispose();
  }

  void submit() {
    final rejection = recoveryPasswordRejection(
      first.text,
      creating: widget.confirm,
      confirmation: widget.confirm ? second.text : null,
    );
    if (rejection != null) {
      setState(() => error = rejection);
    } else {
      Navigator.pop(context, first.text);
    }
  }

  @override
  Widget build(BuildContext context) => AlertDialog(
    title: Text(widget.title),
    content: SingleChildScrollView(
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          if (widget.detail != null) Text(widget.detail!),
          RecoveryPasswordField(
            controller: first,
            autofocus: true,
            errorText: error,
            onChanged: (_) => setState(() {}),
          ),
          if (widget.confirm)
            RecoveryPasswordField(controller: second, label: '再次输入'),
          if (widget.confirm && recoveryPasswordIsShort(first.text))
            const Padding(
              padding: EdgeInsets.only(top: 8),
              child: Text(
                '6 到 7 位密码更容易被离线猜测。可以继续设置，但建议使用更长的密码。PBKDF2 不能完全抵消这个风险。',
              ),
            ),
        ],
      ),
    ),
    actions: [
      TextButton(
        onPressed: () => Navigator.pop(context),
        child: const Text('取消'),
      ),
      TextButton(onPressed: submit, child: const Text('确定')),
    ],
  );
}

class RecoveryPasswordField extends StatefulWidget {
  const RecoveryPasswordField({
    required this.controller,
    this.label = '恢复密码',
    this.errorText,
    this.enabled = true,
    this.autofocus = false,
    this.onChanged,
    super.key,
  });
  final TextEditingController controller;
  final String label;
  final String? errorText;
  final bool enabled;
  final bool autofocus;
  final ValueChanged<String>? onChanged;
  @override
  State<RecoveryPasswordField> createState() => _RecoveryPasswordFieldState();
}

class _RecoveryPasswordFieldState extends State<RecoveryPasswordField> {
  bool _visible = false;
  @override
  Widget build(BuildContext context) {
    return TextField(
      controller: widget.controller,
      obscureText: !_visible,
      autofocus: widget.autofocus,
      enabled: widget.enabled,
      autocorrect: false,
      enableSuggestions: false,
      keyboardType: TextInputType.visiblePassword,
      onChanged: widget.onChanged,
      decoration: InputDecoration(
        labelText: widget.label,
        errorText: widget.errorText,
        suffixIcon: IconButton(
          tooltip: _visible ? '隐藏密码' : '显示密码',
          onPressed: () => setState(() => _visible = !_visible),
          icon: Icon(
            _visible
                ? Icons.visibility_off_outlined
                : Icons.visibility_outlined,
          ),
        ),
      ),
    );
  }
}

Future<void> saveRecoveryBundle(
  BuildContext context,
  LocalDatabaseRuntime runtime,
) async {
  try {
    final Uint8List bytes = await runtime.recoveryBundle();
    final plaintext = recoveryBundleDeclaresPlaintext(bytes);
    if (!context.mounted) return;
    final saved = await FilePicker.saveFile(
      dialogTitle: '导出加密恢复包',
      fileName: 'dailytick-recovery.zip',
      bytes: bytes,
      mimeType: 'application/zip',
    );
    if (!context.mounted || saved == null) return;
    showAppNotice(
      context,
      plaintext
          ? '已导出恢复包。其中包含未加密的数据库文件，请不要公开分享。'
          : '已导出恢复包。这次的数据库文件已加密，但它不是明文 JSON。请分开保管文件和恢复密码。',
    );
  } catch (error) {
    if (context.mounted) {
      showAppNotice(
        context,
        encryptionFailure(error),
        kind: AppNoticeKind.error,
      );
    }
  }
}
