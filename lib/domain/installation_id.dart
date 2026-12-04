import 'package:habitdone/domain/habit_uuid.dart';

final installationIdPattern = RegExp(
  r'^[0-9a-f]{8}-[0-9a-f]{4}-4[0-9a-f]{3}-[89ab][0-9a-f]{3}-[0-9a-f]{12}$',
);

bool isInstallationId(String value) => installationIdPattern.hasMatch(value);

String shortInstallationId(String id) {
  final compact = id.replaceAll('-', '');
  return compact.substring(compact.length - 8);
}

abstract class InstallationStore {
  Future<String?> read();
  Future<void> write(String id);
}

class MemoryInstallationStore implements InstallationStore {
  MemoryInstallationStore([this.value]);

  String? value;

  @override
  Future<String?> read() async => value;

  @override
  Future<void> write(String id) async {
    value = id;
  }
}

/// Reads the saved installation id, or creates one. Habit backup does not call this.
Future<String> currentInstallationId(InstallationStore store) async {
  final existing = await store.read();
  if (existing != null && isInstallationId(existing)) {
    return existing;
  }
  final created = newHabitUuid();
  await store.write(created);
  return created;
}
