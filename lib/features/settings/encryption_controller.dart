import 'dart:async';

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:habitdone/data/database_runtime.dart';
import 'package:habitdone/features/home/home_controller.dart';

final localDatabaseRuntimeProvider = Provider<LocalDatabaseRuntime>(
  (ref) => LocalDatabaseRuntime.instance,
);

final databaseModeProvider = StreamProvider<DatabaseMode>((ref) {
  final runtime = ref.watch(localDatabaseRuntimeProvider);
  return Stream.multi((controller) {
    final subscription = runtime.changes.stream.listen(controller.add);
    controller.add(runtime.mode);
    controller.onCancel = subscription.cancel;
  });
});

// Opening and key reconciliation use the same executor as all app/widget queries.
final encryptionGateProvider = FutureProvider<void>(
  (ref) async {
    await ref.watch(databaseProvider).customSelect('SELECT 1').get();
  },
  // Surface a failed unlock immediately; the recovery page owns explicit retry.
  // Riverpod's default automatic retries otherwise keep the startup gate loading.
  retry: (_, _) => null,
);
