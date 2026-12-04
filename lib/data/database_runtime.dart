import 'dart:async';
import 'dart:io';

import 'package:drift/drift.dart';
import 'package:drift/native.dart';
import 'package:flutter_secure_storage/flutter_secure_storage.dart';
import 'package:flutter/services.dart';
import 'package:habitdone/data/database_access.dart';
import 'package:habitdone/data/database_cipher.dart';
import 'package:habitdone/data/database_encryption.dart';
import 'package:habitdone/data/database_recovery_bundle.dart';
import 'package:habitdone/data/device_database_key.dart';
import 'package:path_provider/path_provider.dart';

enum DatabaseMode { opening, plaintext, encrypted, migrating, recovery, failed }

class LocalDatabaseRuntime {
  LocalDatabaseRuntime(
    this.location,
    this.keys, {
    this.probe,
    this.protectWidgetCache,
  }) {
    executor = ManagedDatabaseExecutor(
      _open,
      onOpenError: (error) => _state(DatabaseMode.failed, error),
    );
  }
  static final instance = LocalDatabaseRuntime(
    getApplicationDocumentsDirectory,
    const SecureDatabaseKeyStore(FlutterSecureStorage()),
    protectWidgetCache: () async {
      if (Platform.isAndroid) {
        await const MethodChannel('top.ke4989.dailytick/widgets')
            .invokeMethod<void>('protectCache');
      }
    },
  );
  final Future<Directory> Function() location;
  final DatabaseKeyStore keys;
  final DatabaseMigrationProbe? probe;
  final Future<void> Function()? protectWidgetCache;
  late final ManagedDatabaseExecutor executor;
  final changes = StreamController<DatabaseMode>.broadcast();
  DatabaseMode mode = DatabaseMode.opening;
  Object? problem;
  DatabaseEncryption? _encryption;
  RandomAccessFile? _lock;

  void _state(DatabaseMode next, [Object? error]) {
    mode = next;
    problem = error;
    changes.add(next);
  }

  Future<DatabaseEncryption> get encryption async {
    if (_encryption != null) return _encryption!;
    final directory = await location();
    await directory.create(recursive: true);
    final lock = await File('${directory.path}/database-owner.lock')
        .open(mode: FileMode.append);
    try {
      await lock.lock(FileLock.exclusive);
    } catch (_) {
      await lock.close();
      rethrow;
    }
    _lock = lock;
    return _encryption = DatabaseEncryption(directory, keys, probe: probe);
  }

  Future<QueryExecutor> _open() async {
    try {
      final store = await encryption;
      final key = await store.keyForOpen();
      final database = NativeDatabase(
        store.databaseFile,
        setup: (db) => configureDatabaseCipher(db, key),
      );
      _state(key == null ? DatabaseMode.plaintext : DatabaseMode.encrypted);
      return database;
    } catch (error) {
      _state(
        error is DatabaseRecoveryRequired
            ? DatabaseMode.recovery
            : DatabaseMode.failed,
        error,
      );
      rethrow;
    }
  }

  Future<void> convert({required bool enabled, required String password}) =>
      executor.replace(() async {
        _state(DatabaseMode.migrating);
        final store = await encryption;
        try {
          if (enabled) {
            await protectWidgetCache?.call();
            await store.enable(password);
          } else {
            await store.disable(password);
          }
        } finally {
          // Reconcile actual files even after I/O failure; never claim "unchanged" blindly.
          try {
            final key = await store.keyForOpen();
            _state(
              key == null ? DatabaseMode.plaintext : DatabaseMode.encrypted,
            );
          } catch (error) {
            _state(
              error is DatabaseRecoveryRequired
                  ? DatabaseMode.recovery
                  : DatabaseMode.failed,
              error,
            );
          }
        }
      });

  Future<void> changePassword(String current, String next) =>
      executor.access.run(() async {
        await (await encryption).changePassword(current, next);
      });

  Future<Uint8List> recoveryBundle() => executor.replace(() async {
    return buildDatabaseRecoveryBundle(await encryption);
  });

  Future<void> recover(String password) => executor.replace(() async {
    final store = await encryption;
    await store.restore(password);
    final key = await store.keyForOpen();
    _state(key == null ? DatabaseMode.plaintext : DatabaseMode.encrypted);
  });

  Future<void> dispose() async {
    await executor.close();
    await _lock?.close();
    await changes.close();
  }
}
