import 'dart:convert';
import 'dart:io';
import 'dart:typed_data';

import 'package:habitdone/data/database_cipher.dart';
import 'package:habitdone/data/database_key.dart';
import 'package:path/path.dart' as p;

class DatabaseRecoveryRequired implements Exception {
  const DatabaseRecoveryRequired();
}

class DatabaseFileMissing implements Exception {
  const DatabaseFileMissing();
}

abstract interface class DatabaseKeyStore {
  Future<Uint8List?> read();
  Future<void> write(Uint8List key);
  Future<void> delete();
}

bool sameDatabaseKey(List<int> a, List<int> b) {
  if (a.length != b.length) return false;
  var diff = 0;
  for (var i = 0; i < a.length; i++) {
    diff |= a[i] ^ b[i];
  }
  return diff == 0;
}

enum DatabaseMigrationPoint {
  keyStored,
  recoverySaved,
  beforeStart,
  journalWritten,
  checkpointed,
  copyStarted,
  copyCreated,
  rekeyed,
  copyWritten,
  copyVerified,
  journalReady,
  beforeReplace,
  originalRenamed,
  replaced,
  stateWritten,
  previousDeleted,
  cleaned,
}

typedef DatabaseMigrationProbe = Future<void> Function(
  DatabaseMigrationPoint point,
);

/// Caller holds the process-wide executor barrier; the open owner holds a file lock.
/// The journal is durable before a copy/rename. Its removal is the final commit.
class DatabaseEncryption {
  DatabaseEncryption(this.directory, this.keys, {this.probe});
  final Directory directory;
  final DatabaseKeyStore keys;
  final DatabaseMigrationProbe? probe;

  File get databaseFile => File(p.join(directory.path, 'habit_local.sqlite'));
  File get _state => File(p.join(directory.path, 'database-encryption.json'));
  File get recovery => File(p.join(directory.path, 'database-recovery.json'));
  File get journal => File(p.join(directory.path, 'database-migration.json'));
  File get _previous => File('${databaseFile.path}.prev');
  File get _next => File('${databaseFile.path}.next');

  Future<Uint8List?> _deviceKey() async {
    try {
      return await keys.read();
    } on FormatException {
      throw const DatabaseRecoveryRequired();
    }
  }

  Future<bool> get enabled async => await keyForOpen() != null;

  Future<Uint8List?> keyForOpen() async {
    if (await journal.exists()) await _reconcile();
    if (await _previous.exists() ||
        await _next.exists() ||
        await File('${databaseFile.path}.encrypting').exists() ||
        await File('${databaseFile.path}.decrypting').exists()) {
      throw const DatabaseUnreadable();
    }
    if (await databaseFile.exists() && await databaseFile.length() == 0) {
      final leftover =
          await _state.exists() ||
          await recovery.exists() ||
          await journal.exists() ||
          await _previous.exists() ||
          await _next.exists() ||
          await _deviceKey() != null;
      if (!leftover) return null;
    }
    if (!await databaseFile.exists()) {
      if (await _state.exists() ||
          await recovery.exists() ||
          await File('${_state.path}.tmp').exists() ||
          await File('${recovery.path}.tmp').exists() ||
          await File('${journal.path}.tmp').exists() ||
          await _previous.exists() ||
          await _next.exists() ||
          await _deviceKey() != null) {
        throw const DatabaseFileMissing();
      }
      return null; // Only a genuinely new install may create a database.
    }
    if (databaseOpens(databaseFile.path, null)) {
      await _discardUnusedWraps();
      return null;
    }
    final key = await _deviceKey();
    if (key == null || !databaseOpens(databaseFile.path, key)) {
      throw const DatabaseRecoveryRequired();
    }
    return key;
  }

  Future<void> _reconcile() async {
    final log = await _json(journal);
    if (log['version'] != 1 ||
        log['from'] is! bool ||
        log['to'] is! bool ||
        !const {'preparing', 'ready'}.contains(log['phase'])) {
      throw const DatabaseUnreadable();
    }
    final fromEncrypted = log['from'] as bool;
    final toEncrypted = log['to'] as bool;
    Uint8List? key;
    if (fromEncrypted || toEncrypted) key = await _deviceKey();
    final sourceKey = fromEncrypted ? key : null;
    final targetKey = toEncrypted ? key : null;
    // After the first rename the old file remains authoritative until the second.
    if (!await databaseFile.exists()) {
      if (!await _previous.exists()) throw const DatabaseFileMissing();
      if (fromEncrypted && key == null) throw const DatabaseRecoveryRequired();
      if (!databaseOpens(_previous.path, sourceKey)) {
        throw const DatabaseRecoveryRequired();
      }
      await _previous.rename(databaseFile.path);
    }
    final plain = databaseOpens(databaseFile.path, null);
    final actualEncrypted = !plain;
    if (actualEncrypted &&
        (key == null || !databaseOpens(databaseFile.path, key))) {
      throw const DatabaseRecoveryRequired();
    }
    if (actualEncrypted == toEncrypted && log['phase'] == 'ready') {
      if (await databaseFingerprint(databaseFile.path, targetKey) !=
          log['fingerprint']) {
        throw const DatabaseUnreadable();
      }
      await _writeState(toEncrypted);
      await _cleanup(toEncrypted);
      return;
    }
    if (actualEncrypted != fromEncrypted) throw const DatabaseUnreadable();
    if (!databaseOpens(databaseFile.path, sourceKey)) {
      throw const DatabaseUnreadable();
    }
    await _writeState(fromEncrypted);
    await _cleanup(fromEncrypted);
  }

  Future<void> enable(
    String password, {
    int iterations = databaseKdfIterations,
  }) async {
    if (recoveryPasswordRejection(password, creating: true) != null) {
      throw ArgumentError('恢复密码至少 6 个字符');
    }
    if (!await databaseFile.exists()) throw const DatabaseFileMissing();
    if (await keyForOpen() != null) {
      throw StateError('Database is already encrypted');
    }
    await databaseFingerprint(databaseFile.path, null);
    final key = randomDatabaseKey();
    final wrapped = await wrapDatabaseKey(
      key,
      password,
      iterations: iterations,
    );
    try {
      await keys.write(key);
      await _hit(DatabaseMigrationPoint.keyStored);
      await _atomicJson(
        recovery,
        wrapped,
      ); // Both wraps exist before any rename.
      await _hit(DatabaseMigrationPoint.recoverySaved);
      await _convert(null, key);
    } catch (_) {
      await _discardUnusedWraps();
      rethrow;
    }
  }

  Future<void> disable(String password) async {
    final key = await passwordKey(password);
    await _convert(key, null);
  }

  Future<Uint8List> passwordKey(String password) async {
    final key = await unwrapDatabaseKey(await _json(recovery), password);
    if (!await databaseFile.exists()) throw const DatabaseFileMissing();
    if (!databaseOpens(databaseFile.path, key)) {
      throw const DatabaseUnreadable();
    }
    return key;
  }

  Future<void> _convert(Uint8List? from, Uint8List? to) async {
    await _hit(DatabaseMigrationPoint.beforeStart);
    final fingerprint = await databaseFingerprint(databaseFile.path, from);
    final log = <String, Object?>{
      'version': 1,
      'from': from != null,
      'to': to != null,
      'phase': 'preparing',
    };
    await _atomicJson(journal, log);
    await _hit(DatabaseMigrationPoint.journalWritten);
    checkpointDatabase(databaseFile.path, from);
    await _hit(DatabaseMigrationPoint.checkpointed);
    await _hit(DatabaseMigrationPoint.copyStarted);
    await databaseCopy(
      databaseFile.path,
      _next.path,
      from,
      to,
      copied: () => _hit(DatabaseMigrationPoint.copyCreated),
      rekeyed: () => _hit(DatabaseMigrationPoint.rekeyed),
    );
    await _hit(DatabaseMigrationPoint.copyWritten);
    if (await databaseFingerprint(_next.path, to) != fingerprint ||
        (to != null && databaseOpens(_next.path, null))) {
      throw const DatabaseUnreadable();
    }
    await _hit(DatabaseMigrationPoint.copyVerified);
    await _atomicJson(journal, {
      ...log,
      'phase': 'ready',
      'fingerprint': fingerprint,
    });
    await _hit(DatabaseMigrationPoint.journalReady);
    await _hit(DatabaseMigrationPoint.beforeReplace);
    await databaseFile.rename(_previous.path);
    await _hit(DatabaseMigrationPoint.originalRenamed);
    await _next.rename(databaseFile.path);
    await _hit(DatabaseMigrationPoint.replaced);
    await _writeState(to != null);
    await _hit(DatabaseMigrationPoint.stateWritten);
    await _cleanup(to != null);
  }

  /// A plaintext database with no migration copy does not need a DEK wrap.
  /// Journal, previous and next files keep their wraps for reconciliation.
  Future<void> _discardUnusedWraps() async {
    if (await journal.exists() ||
        await _previous.exists() ||
        await _next.exists()) {
      return;
    }
    if (!databaseOpens(databaseFile.path, null)) return;
    try {
      if (await recovery.exists() &&
          await FileSystemEntity.type(recovery.path) ==
              FileSystemEntityType.file) {
        await recovery.delete();
      }
    } on FileSystemException {
      // A cleanup failure must not make the plaintext database unopenable.
    }
    try {
      if (await keys.read() != null) await keys.delete();
    } catch (_) {
      try {
        await keys.delete();
      } catch (_) {
        // The unreadable key entry stays until a later open can remove it.
      }
    }
  }

  Future<void> _cleanup(bool encrypted) async {
    // All deletions are known migration-owned files; never erase the current database.
    for (final file in [
      _previous,
      _next,
      File('${_next.path}-journal'),
      File('${_next.path}-wal'),
      File('${_next.path}-shm'),
    ]) {
      if (await file.exists()) await file.delete();
    }
    await _hit(DatabaseMigrationPoint.previousDeleted);
    if (!encrypted) {
      if (await recovery.exists()) await recovery.delete();
      await keys
          .delete(); // Only after the plaintext current file has been verified.
    }
    if (await journal.exists()) await journal.delete();
    await _hit(DatabaseMigrationPoint.cleaned);
  }

  Future<void> changePassword(
    String current,
    String next, {
    int iterations = databaseKdfIterations,
  }) async {
    if (recoveryPasswordRejection(next, creating: true) != null) {
      throw ArgumentError('恢复密码至少 6 个字符');
    }
    final key = await passwordKey(current);
    await _atomicJson(
      recovery,
      await wrapDatabaseKey(key, next, iterations: iterations),
    );
  }

  Future<void> restore(String password) async {
    final key = await unwrapDatabaseKey(await _json(recovery), password);
    final candidates = [databaseFile, _previous];
    if (!candidates.any(
      (file) => file.existsSync() && databaseOpens(file.path, key),
    )) {
      if (!candidates.any((file) => file.existsSync())) {
        throw const DatabaseFileMissing();
      }
      throw const DatabaseUnreadable();
    }
    await keys.write(key);
    await keyForOpen(); // Completes interrupted migration before normal access.
  }

  Future<void> _writeState(bool encrypted) =>
      _atomicJson(_state, {'version': 1, 'enabled': encrypted});
  Future<void> _hit(DatabaseMigrationPoint point) async {
    await probe?.call(point);
  }

  Future<Map<String, Object?>> _json(File file) async {
    try {
      final value = jsonDecode(await file.readAsString());
      if (value is! Map<String, dynamic>) throw const FormatException();
      return value;
    } on FormatException {
      throw const DatabaseUnreadable();
    }
  }

  Future<void> _atomicJson(File file, Map<String, Object?> value) async {
    final temporary = File('${file.path}.tmp');
    await temporary.writeAsString(jsonEncode(value), flush: true);
    await temporary.rename(
      file.path,
    ); // Same filesystem atomic replace; never delete-before-rename.
  }
}
