import 'package:habitdone/data/local_backup.dart';
import 'package:habitdone/data/webdav_client.dart';
import 'package:habitdone/domain/installation_id.dart';

List<WebDavEntry> visibleBackupEntries(List<WebDavEntry> entries) {
  return [
    for (final entry in entries)
      if (entry.collection ||
          entry.name.endsWith('.source') ||
          isStandardBackupName(entry.name))
        entry,
  ];
}

class BackupPlacement {
  const BackupPlacement({required this.file, this.sourceId, this.sidecar});

  final WebDavEntry file;
  final String? sourceId;
  final String? sidecar;
}

class ManualSplit {
  const ManualSplit({required this.current, required this.other});

  final List<BackupPlacement> current;
  final List<BackupPlacement> other;
}

class AutoInventory {
  const AutoInventory({required this.otherIds, required this.legacyFiles});

  final List<String> otherIds;
  final List<WebDavEntry> legacyFiles;
}

String manualSourceName(String backupName, String installationId) {
  if (!isInstallationId(installationId)) {
    throw ArgumentError(installationId);
  }
  return '$backupName--$installationId.source';
}

String? confirmedSourceId({
  required String sidecarName,
  required String backupName,
  required String? body,
}) {
  final fromName = sourceIdFor(sidecarName, backupName);
  if (fromName == null || body == null || body.trim() != fromName) {
    return null;
  }
  return fromName;
}

BackupPlacement placementFromSource({
  required WebDavEntry file,
  required List<String> sidecars,
  required String? body,
}) {
  final matches = [
    for (final name in sidecars)
      if (sourceIdFor(name, file.name) != null) name,
  ];
  if (matches.length != 1) {
    return BackupPlacement(file: file);
  }
  final id = confirmedSourceId(
    sidecarName: matches.single,
    backupName: file.name,
    body: body,
  );
  if (id == null) {
    return BackupPlacement(file: file);
  }
  return BackupPlacement(file: file, sourceId: id, sidecar: matches.single);
}

String? sidecarForDeletion(BackupPlacement file) {
  final id = file.sourceId;
  final sidecar = file.sidecar;
  if (id == null || sidecar == null || !isInstallationId(id)) {
    return null;
  }
  return sidecar == manualSourceName(file.file.name, id) ? sidecar : null;
}

String manualUploadNotice({required bool sourceSaved}) {
  return sourceSaved ? '已上传' : '备份已上传，来源标记保存失败';
}

String manualDeleteNotice({required bool sourceLeft}) {
  return sourceLeft ? '备份已删除，来源标记未清理' : '已删除';
}

String? sourceIdFor(String sidecarName, String backupName) {
  final prefix = '$backupName--';
  const suffix = '.source';
  if (!sidecarName.startsWith(prefix) || !sidecarName.endsWith(suffix)) {
    return null;
  }
  final id = sidecarName.substring(
    prefix.length,
    sidecarName.length - suffix.length,
  );
  return isInstallationId(id) ? id : null;
}

Future<ManualSplit> loadManualSplit({
  required List<WebDavEntry> entries,
  required String currentId,
  required Future<String?> Function(String sidecarName) readBody,
}) async {
  final sidecars = [
    for (final entry in entries)
      if (!entry.collection && entry.name.endsWith('.source')) entry.name,
  ];
  final current = <BackupPlacement>[];
  final other = <BackupPlacement>[];
  for (final entry in entries) {
    if (entry.collection || !entry.name.toLowerCase().endsWith('.json')) {
      continue;
    }
    final names = [
      for (final name in sidecars)
        if (sourceIdFor(name, entry.name) != null) name,
    ];
    String? body;
    var readFailed = false;
    if (names.length == 1) {
      try {
        body = await readBody(names.single);
      } on WebDavException {
        readFailed = true;
      }
    }
    final placement = readFailed
        ? BackupPlacement(
            file: entry,
            sourceId: sourceIdFor(names.single, entry.name),
            sidecar: names.single,
          )
        : placementFromSource(file: entry, sidecars: names, body: body);
    if (placement.sourceId == currentId) {
      current.add(placement);
    } else {
      other.add(placement);
    }
  }
  return ManualSplit(current: current, other: other);
}

ManualSplit splitManualFiles(List<WebDavEntry> entries, String currentId) {
  final sidecars = [
    for (final entry in entries)
      if (entry.name.endsWith('.source')) entry.name,
  ];
  final current = <BackupPlacement>[];
  final other = <BackupPlacement>[];
  for (final entry in entries) {
    if (entry.collection || !entry.name.toLowerCase().endsWith('.json')) {
      continue;
    }
    final matches = <({String id, String name})>[];
    for (final name in sidecars) {
      final id = sourceIdFor(name, entry.name);
      if (id != null) {
        matches.add((id: id, name: name));
      }
    }
    final placement = BackupPlacement(
      file: entry,
      sourceId: matches.length == 1 ? matches.single.id : null,
      sidecar: matches.length == 1 ? matches.single.name : null,
    );
    if (placement.sourceId == currentId) {
      current.add(placement);
    } else {
      other.add(placement);
    }
  }
  return ManualSplit(current: current, other: other);
}

AutoInventory readAutoInventory(List<WebDavEntry> entries, String currentId) {
  final otherIds = <String>[];
  final legacyFiles = <WebDavEntry>[];
  for (final entry in entries) {
    if (entry.collection) {
      if (isInstallationId(entry.name) && entry.name != currentId) {
        otherIds.add(entry.name);
      }
      continue;
    }
    if (entry.name.toLowerCase().endsWith('.json')) {
      legacyFiles.add(entry);
    }
  }
  otherIds.sort();
  return AutoInventory(otherIds: otherIds, legacyFiles: legacyFiles);
}

class CloudDirectoryView {
  const CloudDirectoryView({
    this.account = '',
    this.manual = true,
    this.files = const [],
    this.confirmed = false,
    this.error,
  });

  final String account;
  final bool manual;
  final List<BackupPlacement> files;
  final bool confirmed;
  final String? error;

  bool get showEmpty => confirmed && error == null && files.isEmpty;
}

CloudDirectoryView beginCloudLoad(
  CloudDirectoryView current, {
  required String account,
  required bool manual,
}) {
  final same =
      current.confirmed &&
      current.account == account &&
      current.manual == manual;
  if (!same) {
    return CloudDirectoryView(account: account, manual: manual);
  }
  return CloudDirectoryView(
    account: account,
    manual: manual,
    files: current.files,
    confirmed: true,
  );
}

CloudDirectoryView finishCloudLoad(
  CloudDirectoryView pending,
  List<BackupPlacement> files,
) {
  return CloudDirectoryView(
    account: pending.account,
    manual: pending.manual,
    files: files,
    confirmed: true,
  );
}

CloudDirectoryView failCloudLoad(CloudDirectoryView pending, String message) {
  return CloudDirectoryView(
    account: pending.account,
    manual: pending.manual,
    files: pending.confirmed ? pending.files : const [],
    confirmed: pending.confirmed,
    error: message,
  );
}
