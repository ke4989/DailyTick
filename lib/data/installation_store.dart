import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:habitdone/domain/installation_id.dart';

const installationChannel = MethodChannel('top.ke4989.dailytick/installation');

class PlatformInstallationStore implements InstallationStore {
  const PlatformInstallationStore();

  @override
  Future<String?> read() => installationChannel.invokeMethod<String>('read');

  @override
  Future<void> write(String id) async {
    await installationChannel.invokeMethod<void>('write', id);
  }
}

final installationIdProvider = FutureProvider<String>((ref) {
  return currentInstallationId(const PlatformInstallationStore());
});
