import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:habitdone/data/storage_auth.dart';
import 'package:habitdone/features/home/storage_auth_provider.dart';
import 'package:habitdone/features/home/storage_auth_dialog.dart';
import 'package:habitdone/theme/app_theme.dart';
import 'package:material_ui/material_ui.dart';

class StorageProtectionPage extends ConsumerStatefulWidget {
  const StorageProtectionPage({super.key});
  @override
  ConsumerState<StorageProtectionPage> createState() =>
      _StorageProtectionPageState();
}

class _StorageProtectionPageState extends ConsumerState<StorageProtectionPage> {
  bool _flow = false;
  Future<void> _manage({bool change = false}) async {
    if (_flow) return;
    final auth = ref.read(storageAuthProvider);
    setState(() => _flow = true);
    try {
      final wasEnabled = auth.enabled;
      if (wasEnabled) {
        final ok = await showStorageAuthentication(context, auth);
        if (!ok || !mounted || !auth.granted) return;
      }
      if (!mounted) return;
      if (change || !wasEnabled) {
        await showStoragePasswordSetup(context, auth);
      } else {
        await auth.disable();
      }
    } finally {
      auth.lock();
      if (mounted) setState(() => _flow = false);
    }
  }

  Future<void> _biometric(bool value) async {
    if (_flow) return;
    final auth = ref.read(storageAuthProvider);
    var saved = false;
    setState(() => _flow = true);
    try {
      if (value) {
        final epoch = auth.epoch;
        bool available;
        try {
          available = await auth.biometrics.available();
        } catch (_) {
          available = false;
        }
        if (!mounted || !auth.foreground || auth.epoch != epoch) return;
        if (!available) {
          auth.error = '设备不支持或尚未录入生物识别';
          return;
        }
      }
      final ok = await showStorageAuthentication(context, auth);
      if (!ok || !mounted) return;
      saved = await auth.setBiometricEnabled(value);
    } finally {
      if (value || !saved) auth.lock();
      if (mounted) setState(() => _flow = false);
    }
  }

  Future<void> _duration(int minutes) async {
    if (_flow) return;
    setState(() => _flow = true);
    try {
      await ref.read(storageAuthProvider).setReverifyMinutes(minutes);
    } finally {
      if (mounted) setState(() => _flow = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final auth = ref.watch(storageAuthProvider);
    return ListenableBuilder(
      listenable: auth,
      builder: (context, _) => Scaffold(
        backgroundColor: AppColors.of(context).page,
        appBar: AppBar(
          title: const Text('收纳区身份验证'),
          backgroundColor: AppColors.of(context).page,
          elevation: 0,
        ),
        body: ListView(
          padding: const EdgeInsets.fromLTRB(16, 8, 16, 28),
          children: [
            Material(
              color: AppColors.of(context).card,
              borderRadius: BorderRadius.circular(20),
              child: Column(
                children: [
                  SwitchListTile(
                    title: const Text('收纳区身份验证'),
                    value: auth.enabled,
                    onChanged: auth.ready && !auth.busy && !_flow
                        ? (_) => _manage()
                        : null,
                  ),
                  if (auth.enabled) ...[
                    SwitchListTile(
                      title: const Text('使用生物识别'),
                      value: auth.biometricEnabled,
                      onChanged: auth.ready && !auth.busy && !_flow
                          ? _biometric
                          : null,
                    ),
                    ListTile(
                      title: const Text('再次验证时间'),
                      trailing: DropdownButton<int>(
                        value: auth.reverifyMinutes,
                        underline: const SizedBox.shrink(),
                        items: [
                          for (final minutes in storageReverifyMinutes)
                            DropdownMenuItem(
                              value: minutes,
                              child: Text(minutes == 0 ? '无限制' : '$minutes 分钟'),
                            ),
                        ],
                        onChanged: auth.ready && !auth.busy && !_flow
                            ? (value) {
                                if (value != null) _duration(value);
                              }
                            : null,
                      ),
                    ),
                    ListTile(
                      title: const Text('更改收纳区密码'),
                      trailing: const Icon(Icons.chevron_right),
                      onTap: auth.ready && !auth.busy && !_flow
                          ? () => _manage(change: true)
                          : null,
                    ),
                  ],
                ],
              ),
            ),
            if (!auth.ready)
              TextButton(onPressed: auth.load, child: const Text('重新读取保护配置')),
            if (!_flow && auth.error != null)
              Padding(
                padding: const EdgeInsets.only(top: 12),
                child: Text(auth.error!),
              ),
            if (auth.enabled)
              Padding(
                padding: const EdgeInsets.fromLTRB(8, 16, 8, 0),
                child: Text(
                  '忘记密码且无法使用生物识别时，无法解除保护。此设置仅保存在当前设备。',
                  style: TextStyle(
                    fontSize: 13,
                    color: AppColors.of(context).muted,
                  ),
                ),
              ),
          ],
        ),
      ),
    );
  }
}
