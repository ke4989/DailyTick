import 'dart:convert';

import 'package:flutter/services.dart';
import 'package:flutter_secure_storage/flutter_secure_storage.dart';
import 'package:habitdone/data/database_encryption.dart';

/// Isolated from backup credentials whose default resetOnError is true.
class SecureDatabaseKeyStore implements DatabaseKeyStore {
  const SecureDatabaseKeyStore(this.storage);
  final FlutterSecureStorage storage;
  static const android = AndroidOptions(
    resetOnError: false,
    storageNamespace: 'dailytick_database',
  );
  static const name = 'dailytick.database.dek';
  @override
  Future<Uint8List?> read() async {
    try {
      final value = await storage.read(key: name, aOptions: android);
      if (value == null) return null;
      final bytes = base64Decode(value);
      if (bytes.length != 32) throw const FormatException('Invalid device key');
      return bytes;
    } on PlatformException {
      throw const DatabaseRecoveryRequired();
    }
  }

  @override
  Future<void> write(Uint8List key) async {
    await storage.write(key: name, value: base64Encode(key), aOptions: android);
    final saved = await read();
    if (saved == null || !sameDatabaseKey(saved, key)) {
      throw const DatabaseRecoveryRequired();
    }
  }

  @override
  Future<void> delete() => storage.delete(key: name, aOptions: android);
}
