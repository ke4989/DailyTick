import 'dart:convert';
import 'dart:io';
import 'dart:isolate';
import 'dart:typed_data';

import 'package:cryptography/cryptography.dart';
import 'package:habitdone/data/database_key.dart';
import 'package:sqlite3/sqlite3.dart';

class DatabaseCipherMissing implements Exception {
  const DatabaseCipherMissing();
}

class DatabaseUnreadable implements Exception {
  const DatabaseUnreadable();
}

bool databaseHasCipher(Database database) =>
    database.select('PRAGMA cipher').isNotEmpty;

void configureDatabaseCipher(Database database, Uint8List? key) {
  if (!databaseHasCipher(database)) throw const DatabaseCipherMissing();
  database.execute("PRAGMA cipher = 'chacha20'");
  if (key != null) {
    database.execute('PRAGMA key = "x\'${databaseKeyHex(key)}\'"');
  }
  database.execute('PRAGMA temp_store = MEMORY');
}

Database openCipherDatabase(
  String path,
  Uint8List? key, {
  OpenMode mode = OpenMode.readWrite,
}) {
  final database = sqlite3.open(path, mode: mode);
  try {
    configureDatabaseCipher(database, key);
    database.select('SELECT count(*) FROM sqlite_master');
    return database;
  } catch (_) {
    database.close();
    rethrow;
  }
}

bool databaseOpens(String path, Uint8List? key) {
  if (!File(path).existsSync() || File(path).lengthSync() == 0) return false;
  try {
    final database = openCipherDatabase(path, key, mode: OpenMode.readOnly);
    database.close();
    return true;
  } on SqliteException {
    return false;
  }
}

void checkpointDatabase(String path, Uint8List? key) {
  final database = openCipherDatabase(path, key);
  try {
    final result = database.select('PRAGMA wal_checkpoint(TRUNCATE)').single;
    if (result.values.first != 0) throw const DatabaseUnreadable();
    if (database.select('PRAGMA journal_mode = DELETE').single.values.first !=
        'delete') {
      throw const DatabaseUnreadable();
    }
  } finally {
    database.close();
  }
}

/// VACUUM includes all committed WAL contents. Only a disposable copy is rekeyed.
Future<void> databaseCopy(
  String source,
  String target,
  Uint8List? from,
  Uint8List? to, {
  Future<void> Function()? copied,
  Future<void> Function()? rekeyed,
}) async {
  if (File(target).existsSync()) {
    throw StateError('Migration copy already exists');
  }
  final task = _CipherCopy(source, target, from, to);
  await Isolate.run(task.copy);
  await copied?.call();
  await Isolate.run(task.rekey);
  await rekeyed?.call();
}

/// All schema and row values are compared, including preferences, notes and receipts.
Future<String> databaseFingerprint(String path, Uint8List? key) =>
    Isolate.run(_Fingerprint(path, key).run);

class _CipherCopy {
  _CipherCopy(this.source, this.target, this.from, this.to);
  final String source, target;
  final Uint8List? from, to;
  void copy() {
    final database = openCipherDatabase(source, from);
    try {
      database.execute("VACUUM INTO '${target.replaceAll("'", "''")}'");
    } finally {
      database.close();
    }
  }

  void rekey() {
    // SQLite3MC's VACUUM INTO preserves the source cipher/key.
    final database = openCipherDatabase(target, from);
    try {
      database.execute(
        to == null
            ? "PRAGMA rekey = ''"
            : 'PRAGMA rekey = "x\'${databaseKeyHex(to!)}\'"',
      );
    } finally {
      database.close();
    }
  }
}

class _Fingerprint {
  _Fingerprint(this.path, this.key);
  final String path;
  final Uint8List? key;
  Future<String> run() async {
    final database = openCipherDatabase(path, key, mode: OpenMode.readOnly);
    try {
      if (database
          .select('PRAGMA integrity_check')
          .any((r) => r.values.first != 'ok')) {
        throw const DatabaseUnreadable();
      }
      final foreignKeys = database.select('PRAGMA foreign_key_check');
      final schema = database.select(
        'SELECT type,name,tbl_name,sql FROM sqlite_master ORDER BY type,name',
      );
      final data = <Object?>[database.userVersion, foreignKeys, schema];
      for (final table in database.select(
        "SELECT name FROM sqlite_master WHERE type='table' ORDER BY name",
      )) {
        final name = table['name'] as String;
        data.add([
          name,
          database.select(
            'SELECT * FROM "${name.replaceAll('"', '""')}" ORDER BY rowid',
          ),
        ]);
      }
      final encoded = jsonEncode(
        data,
        toEncodable: (value) =>
            value is Uint8List ? {'blob': base64Encode(value)} : value,
      );
      return base64Encode((await Sha256().hash(utf8.encode(encoded))).bytes);
    } finally {
      database.close();
    }
  }
}

int databaseCount(String path, Uint8List? key, String table) {
  if (!const {'habits', 'habit_checks', 'sqlite_master'}.contains(table)) {
    throw ArgumentError.value(table);
  }
  final database = openCipherDatabase(path, key, mode: OpenMode.readOnly);
  try {
    return database.select('SELECT count(*) AS c FROM $table').single['c']
        as int;
  } finally {
    database.close();
  }
}
