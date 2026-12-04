import 'package:flutter/widgets.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_secure_storage/flutter_secure_storage.dart';
import 'package:local_auth/local_auth.dart';
import 'package:habitdone/data/storage_auth.dart';

final storageAuthProvider = Provider<StorageAuth>((ref) {
  final auth = StorageAuth(
    const SecureStorageAuthStore(),
    DeviceStorageBiometrics(),
  );
  final lifecycle = _StorageLifecycle(auth);
  WidgetsBinding.instance.addObserver(lifecycle);
  auth.load();
  ref.onDispose(() {
    WidgetsBinding.instance.removeObserver(lifecycle);
    auth.dispose();
  });
  return auth;
});

class SecureStorageAuthStore implements StorageAuthStore {
  const SecureStorageAuthStore();
  static const _storage = FlutterSecureStorage();
  static const _android = AndroidOptions(
    resetOnError: false,
    storageNamespace: 'dailytick_home_storage',
  );
  static const _key = 'dailytick.home-storage.auth.v1';
  @override
  Future<String?> read() => _storage.read(key: _key, aOptions: _android);
  @override
  Future<void> write(String value) =>
      _storage.write(key: _key, value: value, aOptions: _android);
}

class DeviceStorageBiometrics implements StorageBiometrics {
  final _auth = LocalAuthentication();
  @override
  Future<bool> available() async =>
      await _auth.canCheckBiometrics &&
      (await _auth.getAvailableBiometrics()).isNotEmpty;
  @override
  Future<bool> authenticate() => _auth.authenticate(
    localizedReason: '验证身份以访问收纳区',
    biometricOnly: true,
    persistAcrossBackgrounding: false,
  );
  @override
  Future<void> cancel() async {
    await _auth.stopAuthentication();
  }
}

class _StorageLifecycle extends WidgetsBindingObserver {
  _StorageLifecycle(this.auth);
  final StorageAuth auth;
  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    if (state == AppLifecycleState.resumed) auth.resume();
    if (state == AppLifecycleState.inactive) {
      auth.leaveForeground(inactive: true);
    }
    if (state == AppLifecycleState.paused ||
        state == AppLifecycleState.hidden ||
        state == AppLifecycleState.detached) {
      auth.leaveForeground();
    }
  }
}
