import 'package:habitdone/data/storage_auth.dart';
import 'package:habitdone/theme/app_theme.dart';
import 'package:material_ui/material_ui.dart';

Future<bool> showStorageAuthentication(
  BuildContext context,
  StorageAuth auth, {
  bool expand = false,
  bool fresh = true,
}) async {
  auth.error = null;
  if (fresh) auth.lock();
  if (!auth.foreground) return false;
  final epoch = auth.epoch;
  final navigator = Navigator.of(context, rootNavigator: true);
  final route = DialogRoute<bool>(
    context: context,
    themes: InheritedTheme.capture(from: context, to: navigator.context),
    barrierDismissible: false,
    builder: (_) => StoragePasswordDialog(
      auth: auth,
      expand: expand,
      allowBiometric: !expand && auth.biometricEnabled,
    ),
  );
  void revoked() {
    if (epoch != auth.epoch && route.isActive) navigator.removeRoute(route);
  }

  auth.addListener(revoked);
  try {
    final result = await navigator.push(route);
    if (result != true) auth.lock();
    return result == true && auth.epoch == epoch;
  } finally {
    auth.removeListener(revoked);
  }
}

Future<bool> showStoragePasswordSetup(
  BuildContext context,
  StorageAuth auth,
) async {
  auth.error = null;
  final result = await showDialog<bool>(
    context: context,
    barrierDismissible: false,
    builder: (_) => StoragePasswordDialog(auth: auth, creating: true),
  );
  auth.lock();
  return result == true;
}

class StoragePasswordDialog extends StatefulWidget {
  const StoragePasswordDialog({
    required this.auth,
    this.expand = false,
    this.creating = false,
    this.allowBiometric = false,
    this.onComplete,
    super.key,
  });
  final StorageAuth auth;
  final bool expand, creating, allowBiometric;
  final ValueChanged<bool>? onComplete;
  @override
  State<StoragePasswordDialog> createState() => _StoragePasswordDialogState();
}

class _StoragePasswordDialogState extends State<StoragePasswordDialog> {
  final _password = TextEditingController(),
      _confirmation = TextEditingController();
  bool _hidden = true, _confirmationHidden = true, _biometric = false;
  @override
  void initState() {
    super.initState();
    if (widget.allowBiometric) _checkBiometric();
  }

  Future<void> _checkBiometric() async {
    try {
      final available = await widget.auth.biometrics.available();
      if (mounted) {
        setState(() => _biometric = available && widget.auth.biometricEnabled);
      }
    } catch (_) {
      /* Password is always available. */
    }
  }

  @override
  void dispose() {
    _password.dispose();
    _confirmation.dispose();
    super.dispose();
  }

  Future<void> _submit({bool biometric = false}) async {
    final auth = widget.auth;
    final ok = widget.creating
        ? await auth.setPassword(_password.text, _confirmation.text)
        : biometric
        ? await auth.verifyBiometric(expand: widget.expand)
        : await auth.verifyPassword(_password.text, expand: widget.expand);
    if (ok && mounted) _finish(true);
  }

  void _finish(bool value) {
    if (widget.onComplete != null) {
      widget.onComplete!(value);
    } else {
      Navigator.of(context).pop(value);
    }
  }

  @override
  Widget build(BuildContext context) => ListenableBuilder(
    listenable: widget.auth,
    builder: (context, _) {
      final auth = widget.auth;
      return PopScope(
        canPop: !auth.busy,
        child: AlertDialog(
          backgroundColor: AppColors.of(context).card,
          title: Text(widget.creating ? '设置收纳区密码' : '验证收纳区身份'),
          content: SingleChildScrollView(
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                TextField(
                  controller: _password,
                  obscureText: _hidden,
                  enableSuggestions: false,
                  autocorrect: false,
                  decoration: InputDecoration(
                    labelText: widget.creating ? '密码（至少 6 个字符）' : '收纳区密码',
                    suffixIcon: IconButton(
                      tooltip: _hidden ? '显示密码' : '隐藏密码',
                      onPressed: () => setState(() => _hidden = !_hidden),
                      icon: Icon(
                        _hidden
                            ? Icons.visibility_outlined
                            : Icons.visibility_off_outlined,
                      ),
                    ),
                  ),
                  onSubmitted: auth.busy
                      ? null
                      : (_) {
                          if (!widget.creating) _submit();
                        },
                ),
                if (widget.creating)
                  TextField(
                    controller: _confirmation,
                    obscureText: _confirmationHidden,
                    enableSuggestions: false,
                    autocorrect: false,
                    decoration: InputDecoration(
                      labelText: '再次输入密码',
                      suffixIcon: IconButton(
                        tooltip: _confirmationHidden ? '显示确认密码' : '隐藏确认密码',
                        onPressed: () => setState(
                          () => _confirmationHidden = !_confirmationHidden,
                        ),
                        icon: Icon(
                          _confirmationHidden
                              ? Icons.visibility_outlined
                              : Icons.visibility_off_outlined,
                        ),
                      ),
                    ),
                  ),
                if (auth.error != null)
                  Padding(
                    padding: const EdgeInsets.only(top: 12),
                    child: Text(
                      auth.error!,
                      style: TextStyle(
                        color: Theme.of(context).colorScheme.error,
                      ),
                    ),
                  ),
                if (_biometric && auth.biometricEnabled && !widget.creating)
                  Padding(
                    padding: const EdgeInsets.only(top: 12),
                    child: TextButton.icon(
                      onPressed: auth.busy
                          ? null
                          : () => _submit(biometric: true),
                      icon: const Icon(Icons.fingerprint),
                      label: const Text('使用生物识别'),
                    ),
                  ),
              ],
            ),
          ),
          actions: [
            TextButton(
              onPressed: auth.busy ? null : () => _finish(false),
              child: const Text('取消'),
            ),
            FilledButton(
              onPressed: auth.busy ? null : () => _submit(),
              child: Text(
                auth.busy
                    ? '验证中…'
                    : widget.creating
                    ? '保存'
                    : '验证密码',
              ),
            ),
          ],
        ),
      );
    },
  );
}
