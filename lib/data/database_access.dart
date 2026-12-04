import 'dart:async';

import 'package:drift/drift.dart';

/// A lease covers a whole transaction, not just each SQL statement. Migration
/// waits for earlier leases and queues all later reads/writes until reopen.
class DatabaseAccess {
  Future<void> _tail = Future.value();

  Future<void Function()> acquire() {
    final previous = _tail;
    final released = Completer<void>();
    _tail = released.future;
    return previous.then(
      (_) => () {
        if (!released.isCompleted) released.complete();
      },
    );
  }

  Future<T> run<T>(Future<T> Function() action) async {
    final release = await acquire();
    try {
      return await action();
    } finally {
      release();
    }
  }
}

/// Keep the same Drift database/repositories/stream subscriptions while replacing
/// its native connection. No second databaseProvider or writable copy is exposed.
class ManagedDatabaseExecutor extends QueryExecutor {
  ManagedDatabaseExecutor(this.open, {this.onOpenError});
  final Future<QueryExecutor> Function() open;
  final void Function(Object)? onOpenError;
  final access = DatabaseAccess();
  QueryExecutor? _delegate;
  QueryExecutorUser? _user;

  @override
  SqlDialect get dialect => SqlDialect.sqlite;

  Future<QueryExecutor> _database() async {
    if (_delegate == null) {
      final next = await open();
      try {
        await next.ensureOpen(_user!);
        _delegate = next;
      } catch (error) {
        onOpenError?.call(error);
        await next.close();
        rethrow;
      }
    }
    return _delegate!;
  }

  Future<T> _run<T>(Future<T> Function(QueryExecutor) action) =>
      access.run(() async => action(await _database()));

  @override
  Future<bool> ensureOpen(QueryExecutorUser user) {
    _user = user;
    return _run((database) => database.ensureOpen(user));
  }

  @override
  Future<List<Map<String, Object?>>> runSelect(
    String statement,
    List<Object?> args,
  ) => _run((db) => db.runSelect(statement, args));
  @override
  Future<int> runInsert(String statement, List<Object?> args) =>
      _run((db) => db.runInsert(statement, args));
  @override
  Future<int> runUpdate(String statement, List<Object?> args) =>
      _run((db) => db.runUpdate(statement, args));
  @override
  Future<int> runDelete(String statement, List<Object?> args) =>
      _run((db) => db.runDelete(statement, args));
  @override
  Future<void> runCustom(String statement, [List<Object?>? args]) =>
      _run((db) => db.runCustom(statement, args));
  @override
  Future<void> runBatched(BatchedStatements statements) =>
      _run((db) => db.runBatched(statements));

  Future<_Lease> _lease(bool transaction) async {
    final release = await access.acquire();
    try {
      final db = await _database();
      return _Lease(
        transaction ? db.beginTransaction() : db.beginExclusive(),
        release,
      );
    } catch (_) {
      release();
      rethrow;
    }
  }

  @override
  TransactionExecutor beginTransaction() => _ManagedTransaction(_lease(true));
  @override
  QueryExecutor beginExclusive() => _ManagedScope(_lease(false));

  Future<T> replace<T>(Future<T> Function() action) => access.run(() async {
    await _delegate?.close();
    _delegate = null;
    return action();
  });

  @override
  Future<void> close() => access.run(() async {
    await _delegate?.close();
    _delegate = null;
  });
}

class _Lease {
  _Lease(this.executor, this.release);
  final QueryExecutor executor;
  final void Function() release;
}

class _ManagedScope extends QueryExecutor {
  _ManagedScope(this.lease);
  final Future<_Lease> lease;
  @override
  SqlDialect get dialect => SqlDialect.sqlite;
  Future<T> use<T>(Future<T> Function(QueryExecutor) action) async =>
      action((await lease).executor);
  @override
  Future<bool> ensureOpen(QueryExecutorUser user) =>
      use((db) => db.ensureOpen(user));
  @override
  Future<List<Map<String, Object?>>> runSelect(
    String statement,
    List<Object?> args,
  ) => use((db) => db.runSelect(statement, args));
  @override
  Future<int> runInsert(String statement, List<Object?> args) =>
      use((db) => db.runInsert(statement, args));
  @override
  Future<int> runUpdate(String statement, List<Object?> args) =>
      use((db) => db.runUpdate(statement, args));
  @override
  Future<int> runDelete(String statement, List<Object?> args) =>
      use((db) => db.runDelete(statement, args));
  @override
  Future<void> runCustom(String statement, [List<Object?>? args]) =>
      use((db) => db.runCustom(statement, args));
  @override
  Future<void> runBatched(BatchedStatements statements) =>
      use((db) => db.runBatched(statements));
  @override
  TransactionExecutor beginTransaction() => _ManagedTransaction(
    lease.then((l) => _Lease(l.executor.beginTransaction(), () {})),
  );
  @override
  QueryExecutor beginExclusive() => _ManagedScope(
    lease.then((l) => _Lease(l.executor.beginExclusive(), () {})),
  );
  @override
  Future<void> close() async {
    final l = await lease;
    try {
      await l.executor.close();
    } finally {
      l.release();
    }
  }
}

class _ManagedTransaction extends _ManagedScope implements TransactionExecutor {
  _ManagedTransaction(super.lease);
  @override
  bool get supportsNestedTransactions => true;
  @override
  Future<void> send() => _end(false);
  @override
  Future<void> rollback() => _end(true);
  Future<void> _end(bool rollback) async {
    final l = await lease;
    try {
      if (rollback) {
        await (l.executor as TransactionExecutor).rollback();
      } else {
        await (l.executor as TransactionExecutor).send();
      }
    } finally {
      l.release();
    }
  }
}
