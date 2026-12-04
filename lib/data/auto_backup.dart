import 'dart:convert';

import 'package:cryptography/cryptography.dart';
import 'package:habitdone/data/local_backup.dart';
import 'package:habitdone/data/webdav_client.dart';
import 'package:habitdone/domain/installation_id.dart';

enum AutoGate { off, away, busy, waiting, needsPassword, hold, ready }

const autoBackupDirectory = 'AutoBackup';
const autoBackupKeepOptions = [3, 5, 10, 20];
const defaultAutoBackupKeep = 10;

class BackupLock {
  static bool held = false;

  static bool tryBegin() {
    if (held) {
      return false;
    }
    held = true;
    return true;
  }

  static void end() {
    held = false;
  }
}

AutoGate gateAutoBackup({
  required bool enabled,
  required bool resumed,
  required bool busy,
  required bool encrypt,
  required bool hasPassword,
  required DateTime now,
  required DateTime? lastSuccess,
  required int intervalMinutes,
  required DateTime? retryNotBefore,
}) {
  if (!enabled) {
    return AutoGate.off;
  }
  if (!resumed) {
    return AutoGate.away;
  }
  if (busy) {
    return AutoGate.busy;
  }
  if (encrypt && !hasPassword) {
    return AutoGate.needsPassword;
  }
  if (retryNotBefore != null && now.isBefore(retryNotBefore)) {
    return AutoGate.hold;
  }
  if (lastSuccess != null &&
      now.difference(lastSuccess) < Duration(minutes: intervalMinutes)) {
    return AutoGate.waiting;
  }
  return AutoGate.ready;
}

Duration? autoRetryDelay(String kind, int failures) {
  if (kind != 'network' && kind != 'timeout') {
    return null;
  }
  if (failures >= 3) {
    return const Duration(minutes: 10);
  }
  return Duration(seconds: 30 * failures);
}

Future<String> backupDigest(String plain) async {
  final digest = await Sha256().hash(utf8.encode(plain));
  return digest.bytes
      .map((byte) => byte.toRadixString(16).padLeft(2, '0'))
      .join();
}

/// Uploads a new file. A name that already exists is left in place.
Future<String> uploadFreshBackup({
  required WebDavClient client,
  required List<int> bytes,
  required DateTime now,
  required bool Function() stillCurrent,
}) async {
  for (var sequence = 1; sequence <= 30; sequence++) {
    final name = backupFileName(backupStamp(now), sequence);
    final partial = '$name.partial';
    if (!stillCurrent()) {
      throw const WebDavException('备份已取消', stage: 'put', kind: 'cancelled');
    }
    await client.put(partial, bytes);
    if (!stillCurrent()) {
      await _deleteQuiet(client, partial);
      throw const WebDavException('备份已取消', stage: 'put', kind: 'cancelled');
    }
    try {
      await client.move(partial, name);
      return name;
    } on WebDavException catch (error) {
      if (error.status == 412) {
        await _deleteQuiet(client, partial);
        continue;
      }
      if (error.status == 405) {
        if (await client.exists(name)) {
          await _deleteQuiet(client, partial);
          continue;
        }
        await client.put(name, bytes);
        await _deleteQuiet(client, partial);
        return name;
      }
      await _deleteQuiet(client, partial);
      rethrow;
    }
  }
  throw const WebDavException('无法写入新的备份文件', stage: 'put', kind: 'conflict');
}

Future<({bool failed, List<String> removed})> _pruneOldBackups(
  WebDavClient client,
  String uploadedName,
  int keep,
) async {
  try {
    final entries = await client.listJson();
    final plan = planAutoPrune(
      entries: entries,
      keep: keep,
      uploadedName: uploadedName,
    );
    if (!plan.ready) {
      return (failed: true, removed: const <String>[]);
    }
    final removed = <String>[];
    var failed = false;
    for (final name in plan.delete) {
      try {
        await client.delete(name);
        removed.add(name);
      } on WebDavException {
        failed = true;
      }
    }
    return (failed: failed, removed: removed);
  } on WebDavException {
    return (failed: true, removed: const <String>[]);
  }
}

/// Strict filename clock; collections, foreign names and malformed dates survive.
List<String> expiredAutoPartials(List<WebDavEntry> entries, DateTime now) => [
  for (final entry in entries)
    if (!entry.collection && entry.name.endsWith('.json.partial'))
      if (autoBackupTime(
            WebDavEntry(
              name: entry.name.substring(
                0,
                entry.name.length - '.partial'.length,
              ),
            ),
          )
          case final time?)
        if (now.difference(time) > const Duration(hours: 24)) entry.name,
];

bool _isAutoDirectory(WebDavClient client, String installationId) {
  final parts = client.folder.pathSegments
      .where((part) => part.isNotEmpty)
      .toList();
  return isInstallationId(installationId) &&
      parts.length >= 3 &&
      parts[parts.length - 3] == 'DailyTick' &&
      parts[parts.length - 2] == autoBackupDirectory &&
      parts.last == installationId;
}

Future<({bool failed, List<String> removed})> _prunePartials(
  WebDavClient client,
  String uploadedName,
  DateTime now,
  bool Function() stillCurrent,
) async {
  final removed = <String>[];
  var failed = false;
  void recordFailure(Object error) {
    failed = true;
    logWebDav(
      WebDavException(
        '临时文件清理失败',
        stage: 'partial_cleanup',
        kind: error is WebDavException ? error.kind : 'unexpected',
        status: error is WebDavException ? error.status : null,
      ),
    );
  }

  try {
    if (!stillCurrent()) return (failed: false, removed: removed);
    final entries = await client.listEntries(createIfMissing: false);
    if (!entries.any(
      (entry) =>
          !entry.collection &&
          entry.name == uploadedName &&
          isStandardBackupName(entry.name),
    )) {
      return (failed: true, removed: removed);
    }
    for (final name in expiredAutoPartials(entries, now).toSet()) {
      if (!stillCurrent()) break;
      try {
        await client.delete(name);
        removed.add(name);
      } catch (error) {
        recordFailure(error);
      }
    }
  } catch (error) {
    recordFailure(error);
  }
  return (failed: failed, removed: removed);
}

Future<void> _deleteQuiet(WebDavClient client, String name) async {
  try {
    await client.delete(name);
  } on WebDavException {
    return;
  }
}

class AutoBackupAttempt {
  const AutoBackupAttempt({
    required this.outcome,
    this.uploadedHash,
    this.name,
    this.failure,
    this.retentionCleanupFailed = false,
    this.partialCleanupFailed = false,
    this.removed = const [],
    this.removedPartials = const [],
  });

  final String outcome;
  final String? uploadedHash;
  final String? name;
  final WebDavException? failure;
  final bool retentionCleanupFailed, partialCleanupFailed;
  bool get cleanupFailed => retentionCleanupFailed || partialCleanupFailed;
  final List<String> removed;
  final List<String> removedPartials;
  String get cleanupDetail => retentionCleanupFailed && partialCleanupFailed
      ? '备份成功，旧备份与临时文件清理失败'
      : partialCleanupFailed
      ? '备份成功，临时文件清理失败'
      : retentionCleanupFailed
      ? '备份成功，旧文件清理失败'
      : '';
}

class AutoPrunePlan {
  const AutoPrunePlan({required this.delete, required this.ready});

  final List<String> delete;
  final bool ready;
}

/// Oldest standard automatic backups beyond [keep] in the current device directory.
/// Names that are not this app's backup files are ignored.
/// Returns ready false when the new file cannot be seen or would itself be deleted.
AutoPrunePlan planAutoPrune({
  required List<WebDavEntry> entries,
  required int keep,
  required String uploadedName,
}) {
  if (!isStandardBackupName(uploadedName) ||
      !entries.any((entry) => entry.name == uploadedName)) {
    return const AutoPrunePlan(delete: [], ready: false);
  }
  final ranked = <({String name, DateTime time})>[];
  for (final entry in entries) {
    if (!isStandardBackupName(entry.name)) {
      continue;
    }
    final time = autoBackupTime(entry);
    if (time == null) {
      continue;
    }
    ranked.add((name: entry.name, time: time));
  }
  ranked.sort((a, b) {
    final byTime = a.time.compareTo(b.time);
    return byTime != 0 ? byTime : a.name.compareTo(b.name);
  });
  if (!ranked.any((entry) => entry.name == uploadedName)) {
    return const AutoPrunePlan(delete: [], ready: false);
  }
  if (ranked.length <= keep) {
    return const AutoPrunePlan(delete: [], ready: true);
  }
  final victims = ranked
      .take(ranked.length - keep)
      .map((entry) => entry.name)
      .toList();
  if (victims.contains(uploadedName)) {
    return const AutoPrunePlan(delete: [], ready: false);
  }
  return AutoPrunePlan(delete: victims, ready: true);
}

/// Filename stamp only. `backupStamp` writes the device's local clock fields,
/// and this reads those same fields back. Server modification time is not used.
DateTime? autoBackupTime(WebDavEntry entry) {
  final match = standardBackupName.firstMatch(entry.name);
  if (match == null) {
    return null;
  }
  final year = int.parse(match.group(1)!);
  final month = int.parse(match.group(2)!);
  final day = int.parse(match.group(3)!);
  final hour = int.parse(match.group(4)!);
  final minute = int.parse(match.group(5)!);
  final stamp = DateTime(year, month, day, hour, minute);
  if (stamp.year != year ||
      stamp.month != month ||
      stamp.day != day ||
      stamp.hour != hour ||
      stamp.minute != minute) {
    return null;
  }
  return stamp;
}

Future<AutoBackupAttempt> runAutoBackupOnce({
  required bool enabled,
  required bool resumed,
  required bool busy,
  required bool encrypt,
  required String? password,
  required DateTime now,
  required DateTime? lastSuccess,
  required int intervalMinutes,
  required DateTime? retryNotBefore,
  required String? lastHash,
  required bool accountChanged,
  required Future<String> Function() exportPlain,
  required Future<List<int>> Function(String plain) encode,
  required int keep,
  required WebDavClient client,
  required String installationId,
  required bool Function() stillCurrent,
}) async {
  final gate = gateAutoBackup(
    enabled: enabled,
    resumed: resumed,
    busy: busy,
    encrypt: encrypt,
    hasPassword: password != null && password.length >= 6,
    now: now,
    lastSuccess: accountChanged ? null : lastSuccess,
    intervalMinutes: intervalMinutes,
    retryNotBefore: retryNotBefore,
  );
  if (gate == AutoGate.needsPassword) {
    return const AutoBackupAttempt(outcome: 'needsPassword');
  }
  if (gate != AutoGate.ready) {
    return AutoBackupAttempt(outcome: gate.name);
  }
  final plain = await exportPlain();
  final hash = await backupDigest(plain);
  if (!accountChanged && hash == lastHash) {
    return const AutoBackupAttempt(outcome: 'unchanged');
  }
  if (!stillCurrent()) {
    return const AutoBackupAttempt(outcome: 'stale');
  }
  try {
    final bytes = await encode(plain);
    final name = await uploadFreshBackup(
      client: client,
      bytes: bytes,
      now: now,
      stillCurrent: stillCurrent,
    );
    if (!stillCurrent()) {
      return const AutoBackupAttempt(outcome: 'stale');
    }
    if (!_isAutoDirectory(client, installationId)) {
      logWebDav(
        const WebDavException('清理目录不匹配', stage: 'cleanup', kind: 'scope'),
      );
      return AutoBackupAttempt(
        outcome: 'uploaded',
        uploadedHash: hash,
        name: name,
        retentionCleanupFailed: true,
        partialCleanupFailed: true,
      );
    }
    final cleanup = await _pruneOldBackups(client, name, keep);
    final partials = await _prunePartials(client, name, now, stillCurrent);
    return AutoBackupAttempt(
      outcome: 'uploaded',
      uploadedHash: hash,
      name: name,
      retentionCleanupFailed: cleanup.failed,
      partialCleanupFailed: partials.failed,
      removed: cleanup.removed,
      removedPartials: partials.removed,
    );
  } on WebDavException catch (error) {
    return AutoBackupAttempt(outcome: 'failed', failure: error);
  }
}
