import 'dart:async';

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter/gestures.dart';
import 'package:habitdone/features/home/storage_auth_dialog.dart';
import 'package:habitdone/features/home/storage_privacy.dart';
import 'package:material_ui/material_ui.dart';

/// Sits above the Navigator, including sheets/dialogs, without replacing them.
class StoragePrivacyHost extends ConsumerStatefulWidget {
  const StoragePrivacyHost({required this.child, super.key});
  final Widget child;
  @override
  ConsumerState<StoragePrivacyHost> createState() => _StoragePrivacyHostState();
}

class _StoragePrivacyHostState extends ConsumerState<StoragePrivacyHost>
    with WidgetsBindingObserver {
  late final StoragePrivacy _privacy;
  final _pointers = PrivacyPointers(GestureBinding.instance.cancelPointer);
  Completer<bool>? _password;
  int _passwordEpoch = 0, _focusGeneration = 0;
  bool _verifying = false, _confirmExit = false, _wasCovered = false;
  bool _refreshWindow = false;
  FocusNode? _previousFocus;

  @override
  void initState() {
    super.initState();
    _privacy = ref.read(storagePrivacyProvider)..addListener(_changed);
    _privacy.auth.addListener(_changed);
    _privacy.navigation.onBlockedBack = _askExit;
    WidgetsBinding.instance.addObserver(this);
  }

  void _changed() {
    final auth = _privacy.auth, password = _password;
    if (password != null && !password.isCompleted) {
      if (auth.epoch != _passwordEpoch) {
        password.complete(false);
      } else if (auth.granted && auth.expanded && auth.foreground) {
        password.complete(true);
      }
    }
    final covered = _privacy.cover != StorageCover.none;
    if (covered && (!_wasCovered || !auth.interactive)) _pointers.cancel();
    if (covered && !_wasCovered) {
      _previousFocus = FocusManager.instance.primaryFocus;
      _focusGeneration++;
    } else if (!covered && _wasCovered) {
      final focus = _previousFocus, generation = ++_focusGeneration;
      _previousFocus = null;
      WidgetsBinding.instance.addPostFrameCallback((_) {
        if (mounted &&
            generation == _focusGeneration &&
            _privacy.cover == StorageCover.none &&
            focus?.context?.mounted == true &&
            focus!.canRequestFocus) {
          focus.requestFocus();
        }
      });
    }
    _wasCovered = covered;
    if (!covered) _confirmExit = false;
    if (mounted) setState(() {});
  }

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    switch (state) {
      case AppLifecycleState.hidden ||
          AppLifecycleState.paused ||
          AppLifecycleState.detached:
        _refreshWindow = true;
      case AppLifecycleState.resumed:
        if (_refreshWindow || _privacy.window.failed) _privacy.retryWindow();
        _refreshWindow = false;
      case AppLifecycleState.inactive:
        break;
    }
  }

  @override
  void dispose() {
    _privacy.removeListener(_changed);
    _privacy.auth.removeListener(_changed);
    _privacy.navigation.onBlockedBack = null;
    WidgetsBinding.instance.removeObserver(this);
    if (_password != null && !_password!.isCompleted) {
      _password!.complete(false);
    }
    _previousFocus = null;
    super.dispose();
  }

  void _askExit() {
    if (_privacy.cover == StorageCover.inactive ||
        _privacy.cover == StorageCover.preparing) {
      return;
    }
    if (!_privacy.navigation.hasProtectedRoutes) {
      _privacy.auth.lock();
      return;
    }
    setState(() => _confirmExit = true);
  }

  Future<void> _verify() async {
    if (_verifying) return;
    setState(() => _verifying = true);
    try {
      if (!_privacy.auth.ready) await _privacy.auth.load();
      await _privacy.auth.requestExpansion(() {
        if (!mounted) return Future.value(false);
        _passwordEpoch = _privacy.auth.epoch;
        final password = Completer<bool>();
        setState(() => _password = password);
        return password.future;
      });
    } finally {
      if (mounted) {
        setState(() {
          _verifying = false;
          _password = null;
        });
      }
    }
  }

  Widget _gate(StorageCover cover) {
    if (cover == StorageCover.inactive) return const SizedBox.expand();
    if (cover == StorageCover.preparing) {
      return const Center(child: CircularProgressIndicator());
    }
    if (_confirmExit) {
      return AlertDialog(
        title: const Text('返回主页？'),
        content: const Text('未保存的更改将被放弃。'),
        actions: [
          TextButton(
            onPressed: () => setState(() => _confirmExit = false),
            child: const Text('取消'),
          ),
          FilledButton(
            onPressed: () {
              setState(() => _confirmExit = false);
              _privacy.navigation.returnHome(_privacy.auth);
            },
            child: const Text('放弃并返回'),
          ),
        ],
      );
    }
    final password = _password;
    if (password != null && !password.isCompleted) {
      return StoragePasswordDialog(
        auth: _privacy.auth,
        expand: true,
        onComplete: (ok) {
          if (!password.isCompleted) password.complete(ok);
        },
      );
    }
    final unavailable = cover == StorageCover.unavailable;
    return AlertDialog(
      title: Text(unavailable ? '无法启用隐私保护' : '收纳区已锁定'),
      content: _verifying
          ? const Center(heightFactor: 1, child: CircularProgressIndicator())
          : _privacy.auth.error == null
          ? null
          : Text(_privacy.auth.error!),
      actions: [
        TextButton(onPressed: _askExit, child: const Text('返回主页')),
        FilledButton(
          onPressed: _verifying
              ? null
              : unavailable
              ? _privacy.retryWindow
              : _verify,
          child: Text(unavailable ? '重试保护' : '重新验证'),
        ),
      ],
    );
  }

  @override
  Widget build(BuildContext context) {
    final cover = _privacy.cover, covered = cover != StorageCover.none;
    return Listener(
      behavior: HitTestBehavior.translucent,
      onPointerDown: (event) => _pointers.down(event.pointer),
      onPointerUp: (event) => _pointers.end(event.pointer),
      onPointerCancel: (event) => _pointers.end(event.pointer),
      child: Stack(
        fit: StackFit.expand,
        children: [
          ExcludeSemantics(
            excluding: covered,
            child: ExcludeFocus(
              excluding: covered,
              child: AbsorbPointer(absorbing: covered, child: widget.child),
            ),
          ),
          if (covered)
            Positioned.fill(
              child: BlockSemantics(
                child: Material(
                  color: Theme.of(context).scaffoldBackgroundColor
                      .withAlpha(255),
                  child: SafeArea(child: _gate(cover)),
                ),
              ),
            ),
        ],
      ),
    );
  }
}
