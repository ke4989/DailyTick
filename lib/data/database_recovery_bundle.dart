import 'dart:convert';

import 'package:habitdone/domain/home_order.dart';
import 'package:habitdone/domain/detail_card_orders.dart';
import 'package:habitdone/domain/note_visibility.dart';

import 'dart:io';
import 'dart:typed_data';

import 'package:archive/archive.dart' hide Sha256;
import 'package:cryptography/cryptography.dart';
import 'package:habitdone/data/database_cipher.dart';
import 'package:habitdone/data/database_encryption.dart';
import 'package:habitdone/data/database_key.dart';
import 'package:habitdone/data/local_backup.dart';
import 'package:sqlite3/sqlite3.dart';

const recoveryBundleFormat = 'dailytick-recovery';
const recoveryBundleVersion = 1;

/// Reads the database without replacing or deleting it. A verified snapshot is
/// checkpointed only in a temporary copy. `consistent` is false when that copy
/// cannot be proven to match the source.
Future<Uint8List> buildDatabaseRecoveryBundle(DatabaseEncryption store) async {
  Uint8List? key;
  Object? problem;
  try {
    key = await store.keyForOpen();
  } catch (error) {
    problem = error;
  }
  if (problem == null && key == null) throw StateError('数据库未加密');

  final entries = <_BundleEntry>[];
  var consistent = false;
  if (problem == null) {
    final source = store.databaseFile;
    final temp = await Directory.systemTemp.createTemp(
      'dailytick-recovery-snapshot-',
    );
    try {
      final before = await databaseFingerprint(source.path, key);
      final copy = File('${temp.path}/habit_local.sqlite');
      await source.copy(copy.path);
      for (final suffix in ['-wal', '-shm', '-journal']) {
        final sidecar = File('${source.path}$suffix');
        if (await sidecar.exists()) await sidecar.copy('${copy.path}$suffix');
      }
      checkpointDatabase(copy.path, key);
      if (await databaseFingerprint(copy.path, key) == before) {
        entries.add(await _entry(copy, 'database', 'files/habit_local.sqlite'));
        consistent = true;
      }
    } catch (_) {
      consistent = false;
    } finally {
      await temp.delete(recursive: true);
    }
  }
  if (entries.isEmpty) {
    const raw = [
      ('database', 'files/habit_local.sqlite', ''),
      ('wal', 'files/habit_local.sqlite-wal', '-wal'),
      ('shm', 'files/habit_local.sqlite-shm', '-shm'),
      ('journal', 'files/habit_local.sqlite-journal', '-journal'),
      ('previous', 'files/habit_local.sqlite.prev', '.prev'),
      ('next', 'files/habit_local.sqlite.next', '.next'),
    ];
    for (final item in raw) {
      final file = File('${store.databaseFile.path}${item.$3}');
      if (await file.exists()) {
        entries.add(await _entry(file, item.$1, item.$2));
      }
    }
  }
  if (await store.recovery.exists()) {
    entries.add(
      await _entry(store.recovery, 'dek-wrap', 'files/database-recovery.json'),
    );
  }
  if (await store.journal.exists()) {
    entries.add(
      await _entry(store.journal, 'migration', 'files/database-migration.json'),
    );
  }
  if (entries.isEmpty) throw const DatabaseFileMissing();
  final wrap = entries.any((entry) => entry.role == 'dek-wrap');
  final plaintext = [
    for (final entry in entries)
      if (const {'database', 'previous', 'next'}.contains(entry.role) &&
          _sqlitePlaintext(entry.bytes))
        entry.path,
  ];
  final manifest = {
    'format': recoveryBundleFormat,
    'version': recoveryBundleVersion,
    'consistent': consistent && wrap && plaintext.isEmpty,
    'databaseSnapshotVerified': consistent,
    'passwordWrapPresent': wrap,
    'plaintextPresent': plaintext.isNotEmpty,
    'plaintextFiles': plaintext,
    'cipher': {
      'library': 'SQLite3MultipleCiphers',
      'pragmaCipher': 'chacha20',
      'key': 'raw-32-byte',
      'kdf': 'none',
    },
    'files': [for (final entry in entries) entry.manifest],
    'instructions': recoveryBundleInstructions,
  };
  final archive = Archive();
  archive.addFile(ArchiveFile.string('manifest.json', jsonEncode(manifest)));
  archive.addFile(ArchiveFile.string('README.txt', recoveryBundleInstructions));
  for (final entry in entries) {
    archive.addFile(ArchiveFile.bytes(entry.path, entry.bytes));
  }
  return ZipEncoder().encodeBytes(archive);
}

const recoveryBundleInstructions = '''
DailyTick 加密恢复包版本 1。这不是明文 JSON 备份，包内没有恢复密码，也没有明文数据库密钥。
SQLite3MultipleCiphers 参数固定为 PRAGMA cipher = 'chacha20'，密钥是恢复密码解开后的 32 字节原始 DEK：PRAGMA key = "x'<64位十六进制>'"。密码包装使用 database-recovery.json 里记录的 PBKDF2-HMAC-SHA256 次数、salt、nonce 和 AES-256-GCM。
在项目目录执行：dart run tool/recover_database.dart <恢复包.zip> <新的备份.json>
程序会在终端提示恢复密码，输入时不回显，密码不进入命令行。命令只会在解开并验证后写出新的 JSON，不覆盖恢复包。然后在应用中使用“从备份恢复”导入该 JSON。
manifest 的 consistent 为 false 时，包内只是当时读到的文件，不保证能够打开。恢复密码不能修复丢失或损坏的数据库字节。
''';

Future<String> recoverDatabaseBundle(Uint8List bytes, String password) async {
  final archive = ZipDecoder().decodeBytes(bytes);
  final manifestBytes = _named(archive, 'manifest.json');
  final manifest = jsonDecode(utf8.decode(manifestBytes));
  if (manifest is! Map ||
      manifest['format'] != recoveryBundleFormat ||
      manifest['version'] != recoveryBundleVersion) {
    throw const FormatException('无法识别恢复包');
  }
  final listed = manifest['files'];
  if (listed is! List) throw const FormatException('恢复包缺少文件清单');
  final files = <String, Uint8List>{};
  for (final item in listed) {
    if (item is! Map) throw const FormatException('恢复包清单无效');
    final path = item['path'];
    final expected = item['sha256'];
    if (path is! String || expected is! String || !path.startsWith('files/')) {
      throw const FormatException('恢复包清单无效');
    }
    final content = _named(archive, path);
    if (await _sha256(content) != expected) throw const DatabaseUnreadable();
    files[item['role'] as String] = content;
  }
  final wrapBytes = files['dek-wrap'];
  if (wrapBytes == null) throw const FormatException('恢复包缺少密码包装');
  final wrapped = jsonDecode(utf8.decode(wrapBytes));
  if (wrapped is! Map<String, dynamic>) {
    throw const FormatException('恢复包缺少密码包装');
  }
  final key = await unwrapDatabaseKey(wrapped, password);
  final root = await Directory.systemTemp.createTemp(
    'dailytick-recovery-open-',
  );
  try {
    Future<String> exportFrom(Uint8List database, Uint8List? openKey) async {
      final source = File('${root.path}/source.sqlite');
      final plain = File('${root.path}/plain.sqlite');
      if (await source.exists()) await source.delete();
      if (await plain.exists()) await plain.delete();
      await source.writeAsBytes(database, flush: true);
      for (final role in ['wal', 'shm', 'journal']) {
        final bytes = files[role];
        if (bytes != null) {
          final suffix = {
            'wal': '-wal',
            'shm': '-shm',
            'journal': '-journal',
          }[role];
          await File('${source.path}$suffix').writeAsBytes(bytes, flush: true);
        }
      }
      if (openKey == null) return _exportPlain(source.path);
      await databaseCopy(source.path, plain.path, openKey, null);
      return _exportPlain(plain.path);
    }

    Future<String> openRole(String role) {
      final database = files[role];
      if (database == null) throw const DatabaseFileMissing();
      return exportFrom(database, _sqlitePlaintext(database) ? null : key);
    }

    try {
      if (files['database'] == null) throw const DatabaseFileMissing();
      return await openRole('database');
    } on DatabasePasswordRejected {
      rethrow;
    } catch (_) {
      if (files['previous'] == null) throw const DatabaseUnreadable();
      try {
        return await openRole('previous');
      } on DatabaseFileMissing {
        rethrow;
      } catch (_) {
        throw const DatabaseUnreadable();
      }
    }
  } finally {
    await root.delete(recursive: true);
  }
}

String _exportPlain(String path) {
  final database = openCipherDatabase(path, null, mode: OpenMode.readOnly);
  try {
    final prefs = database.select('SELECT * FROM preferences WHERE id = 1');
    final pref = prefs.isEmpty ? null : prefs.single;
    final detailOrders = DetailCardOrders.decode(
      pref?['card_order'] as String? ?? '',
    );
    final excludedNotes = NoteVisibility.excluded(
      pref?['ui_prefs'] as String? ?? '',
    );
    final orderRaw = pref?['home_habit_order'] as String? ?? '';
    final order = orderRaw.isEmpty
        ? const <String>[]
        : (jsonDecode(orderRaw) as List).cast<String>();
    String created(Object? value) => DateTime.fromMillisecondsSinceEpoch(
      (value as int) * 1000,
      isUtc: true,
    ).toIso8601String();
    return LocalBackup(
      weekStart: pref?['week_start'] as int? ?? DateTime.monday,
      showCheckNumbers: (pref?['show_check_numbers'] as int? ?? 1) != 0,
      cardOrder: detailOrders.globalOrder,
      unifiedDetailCardOrder: detailOrders.unified,
      homeHabitOrder: order,
      homeStorageOrder: pref != null && pref.keys.contains('home_storage_order')
          ? decodeHomeOrder(pref['home_storage_order'] as String? ?? '')
          : const [],
      categories: [
        for (final row in database.select(
          'SELECT id, name, sort_order FROM categories ORDER BY id',
        ))
          BackupCategory(
            id: row['id'] as int,
            name: row['name'] as String,
            sortOrder: row['sort_order'] as int,
          ),
      ],
      habits: [
        for (final row in database.select('SELECT * FROM habits ORDER BY id'))
          BackupHabit(
            id: row['id'] as int,
            name: row['name'] as String,
            description: row['description'] as String?,
            emoji: row['emoji'] as String,
            color: row['color'] as int,
            dailyTarget: row['daily_target'] as int,
            periodKind: row['period_kind'] as String,
            periodTarget: row['period_target'] as int,
            categoryId: row['category_id'] as int?,
            startDay: row['start_day'] as String,
            endDay: row['end_day'] as String?,
            archived: (row['archived'] as int) != 0,
            createdAt: created(row['created_at']),
            uuid: row['habit_uuid'] as String?,
            detailCardOrder: detailOrders.byHabit[row['habit_uuid']],
            showInGlobalNotes: !excludedNotes.contains(row['habit_uuid']),
          ),
      ],
      checks: [
        for (final row in database.select(
          'SELECT habit_id, day_key, count FROM checks ORDER BY id',
        ))
          BackupCheck(
            habitId: row['habit_id'] as int,
            dayKey: row['day_key'] as String,
            count: row['count'] as int,
          ),
      ],
      notes: [
        for (final row in database.select(
          'SELECT habit_id, day_key, body FROM habit_notes ORDER BY id',
        ))
          BackupNote(
            habitId: row['habit_id'] as int,
            dayKey: row['day_key'] as String,
            body: row['body'] as String,
          ),
      ],
    ).encode();
  } finally {
    database.close();
  }
}

class _BundleEntry {
  _BundleEntry(this.role, this.path, this.bytes, this.sha256);
  final String role;
  final String path;
  final Uint8List bytes;
  final String sha256;
  Map<String, Object> get manifest => {
    'role': role,
    'path': path,
    'bytes': bytes.length,
    'sha256': sha256,
  };
}

Future<_BundleEntry> _entry(File file, String role, String path) async {
  final bytes = await file.readAsBytes();
  return _BundleEntry(role, path, bytes, await _sha256(bytes));
}

Future<String> _sha256(List<int> bytes) async =>
    (await Sha256().hash(bytes)).bytes
        .map((b) => b.toRadixString(16).padLeft(2, '0'))
        .join();

bool recoveryBundleDeclaresPlaintext(Uint8List bytes) {
  final archive = ZipDecoder().decodeBytes(bytes);
  final manifest = jsonDecode(utf8.decode(_named(archive, 'manifest.json')));
  return manifest is Map && manifest['plaintextPresent'] == true;
}

bool _sqlitePlaintext(List<int> bytes) {
  const header = 'SQLite format 3';
  return bytes.length >= header.length &&
      utf8.decode(bytes.take(header.length).toList(), allowMalformed: true) ==
          header;
}

Uint8List _named(Archive archive, String name) {
  final file = archive.findFile(name);
  final content = file?.readBytes();
  if (content == null) throw const FormatException('恢复包缺少文件');
  return Uint8List.fromList(content);
}
