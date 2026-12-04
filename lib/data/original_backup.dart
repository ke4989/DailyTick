import 'dart:convert';
import 'dart:isolate';
import 'dart:typed_data';

import 'package:habitdone/data/local_backup.dart';
import 'package:habitdone/data/original_backup_crypto.dart';
import 'package:habitdone/data/original_backup_mapping.dart';
import 'package:habitdone/data/original_backup_parameters.dart';
import 'package:habitdone/data/original_backup_timezone.dart';
import 'package:habitdone/data/original_database_backup.dart';

Future<OriginalImport> decodeOriginalBackup(
  Uint8List bytes, {
  required OriginalImportTimeZone timeZone,
}) => Isolate.run(() async {
  final files = await openOriginalArchive(bytes, originalZipPassword);
  final snapshot = files.containsKey('db.sqlite');
  final Map<String, List<Map<String, Object?>>> rows;
  if (snapshot) {
    rows = await readOriginalDatabase(files['db.sqlite']!);
  } else {
    List<Map<String, Object?>> document(String name) {
      final Object? parsed;
      try {
        parsed = jsonDecode(utf8.decode(files[name]!));
      } on FormatException {
        throw const BackupFormatException('原应用文档不是有效 JSON');
      }
      if (parsed is! List || parsed.any((r) => r is! Map<String, Object?>)) {
        throw const BackupFormatException('原应用文档结构尚未验证');
      }
      return parsed.cast<Map<String, Object?>>();
    }

    rows = {
      'habits': document('habits.json'),
      'checks': document('habitCheck.json'),
      'groups': [],
      'notes': [],
    };
  }
  return mapOriginalRows(
    rows: rows,
    timestampsInSeconds: snapshot,
    timeZone: timeZone,
  );
});
