import 'dart:convert';
import 'dart:io';

import 'package:habitdone/data/local_backup.dart';
import 'package:habitdone/data/original_backup.dart';
import 'package:habitdone/data/original_backup_timezone.dart';

/// Run locally. Converted output contains private information and belongs
/// outside version control. Decryption uses the app's centralized fixed parameter.
Future<void> main(List<String> args) async {
  if (args.length != 3) {
    stderr.writeln(
      'Usage: dart run tool/convert_original_backup.dart <backup.hd> <private-output.json> <IANA-zone>',
    );
    exitCode = 64;
    return;
  }
  try {
    final original = await decodeOriginalBackup(
      await File(args[0]).readAsBytes(),
      timeZone: OriginalImportTimeZone.iana(args[2]),
    );
    final encoded = original.backup.encode();
    final decoded = LocalBackup.decode(encoded);
    if (decoded.encode() != encoded) {
      throw StateError('Backup round-trip mismatch');
    }
    final output = File(args[1]);
    if (await output.exists()) {
      stderr.writeln('Output already exists; choose a new filename.');
      exitCode = 73;
      return;
    }
    await output.parent.create(recursive: true);
    await output.writeAsString(encoded, flush: true);
    stdout.writeln(
      jsonEncode({
        'authenticated': true,
        'backup_round_trip': true,
        'habits': decoded.habitCount,
        'checks': decoded.checkCount,
        'cumulative_count': original.cumulativeCount,
        'zero_rows': original.zeroRows,
        'categories': decoded.categoryCount,
        'notes': decoded.noteCount,
        'descriptions': decoded.habits
            .where((h) => (h.description ?? '').isNotEmpty)
            .length,
        'warnings': original.warnings.length,
      }),
    );
  } on BackupFormatException catch (e) {
    stderr.writeln(e.message);
    exitCode = 65;
  }
}
