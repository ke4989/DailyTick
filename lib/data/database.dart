import 'package:drift/drift.dart';
import 'package:habitdone/data/database_runtime.dart';
import 'package:habitdone/domain/habit_uuid.dart';

part 'database.g.dart';

class Categories extends Table {
  IntColumn get id => integer().autoIncrement()();
  TextColumn get name => text()();
  IntColumn get sortOrder => integer().withDefault(const Constant(0))();
}

class Habits extends Table {
  IntColumn get id => integer().autoIncrement()();
  TextColumn get name => text()();
  TextColumn get description => text().nullable()();
  TextColumn get emoji => text().withDefault(const Constant('⭐'))();
  IntColumn get color => integer().withDefault(const Constant(0xA76F54))();
  IntColumn get dailyTarget => integer().withDefault(const Constant(1))();
  TextColumn get periodKind => text().withDefault(const Constant(''))();
  IntColumn get periodTarget => integer().withDefault(const Constant(0))();
  IntColumn get categoryId =>
      integer().nullable().references(Categories, #id)();
  TextColumn get startDay => text().withDefault(const Constant(''))();
  TextColumn get endDay => text().nullable()();
  BoolColumn get archived => boolean().withDefault(const Constant(false))();
  DateTimeColumn get createdAt => dateTime()();
  TextColumn get habitUuid => text().nullable()();
}

class Preferences extends Table {
  IntColumn get id => integer()();
  IntColumn get weekStart => integer()();
  TextColumn get cardOrder => text().withDefault(const Constant(''))();
  BoolColumn get showCheckNumbers =>
      boolean().withDefault(const Constant(true))();
  TextColumn get uiPrefs => text().withDefault(const Constant(''))();
  TextColumn get homeHabitOrder => text().withDefault(const Constant(''))();
  TextColumn get homeStorageOrder => text().withDefault(const Constant(''))();

  @override
  Set<Column<Object>> get primaryKey => {id};
}

class HabitNotes extends Table {
  IntColumn get id => integer().autoIncrement()();
  IntColumn get habitId => integer()();
  TextColumn get dayKey => text()();
  TextColumn get body => text()();
}

class Checks extends Table {
  IntColumn get id => integer().autoIncrement()();
  IntColumn get habitId => integer().references(Habits, #id)();
  TextColumn get dayKey => text()();
  IntColumn get count => integer()();

  @override
  List<Set<Column<Object>>> get uniqueKeys => [
    {habitId, dayKey},
  ];
}

/// Durable delivery receipts; excluded from portable habit backups.
class WidgetOperations extends Table {
  TextColumn get operationId => text()();
  DateTimeColumn get createdAt => dateTime()();

  @override
  Set<Column<Object>> get primaryKey => {operationId};
}

@DriftDatabase(
  tables: [
    Habits,
    Checks,
    Preferences,
    HabitNotes,
    Categories,
    WidgetOperations,
  ],
)
class AppDatabase extends _$AppDatabase {
  AppDatabase(super.executor);

  @override
  int get schemaVersion => 12;

  @override
  MigrationStrategy get migration => MigrationStrategy(
    onCreate: (migrator) async {
      await migrator.createAll();
      await migrator.database.customStatement(
        'CREATE UNIQUE INDEX IF NOT EXISTS habits_habit_uuid ON habits (habit_uuid)',
      );
    },
    onUpgrade: (migrator, from, to) async {
      if (from < 2) {
        await migrator.addColumn(habits, habits.emoji);
        await migrator.addColumn(habits, habits.color);
        await migrator.addColumn(habits, habits.startDay);
        await migrator.addColumn(habits, habits.endDay);
      }
      if (from < 3) {
        await migrator.createTable(preferences);
        await migrator.createTable(habitNotes);
      }
      if (from < 4) {
        await migrator.addColumn(preferences, preferences.cardOrder);
      }
      if (from < 5) {
        await migrator.addColumn(preferences, preferences.showCheckNumbers);
      }
      if (from < 6) {
        await migrator.createTable(categories);
        await migrator.addColumn(habits, habits.periodKind);
        await migrator.addColumn(habits, habits.periodTarget);
        await migrator.addColumn(habits, habits.categoryId);
      }
      if (from < 7) {
        await migrator.addColumn(habits, habits.archived);
      }
      if (from < 8) {
        await migrator.addColumn(preferences, preferences.uiPrefs);
      }
      if (from < 10) {
        await migrator.addColumn(habits, habits.description);
      }
      if (from < 9) {
        await migrator.addColumn(habits, habits.habitUuid);
        final rows = await customSelect('SELECT id FROM habits').get();
        for (final row in rows) {
          await customStatement(
            'UPDATE habits SET habit_uuid = ? WHERE id = ?',
            [newHabitUuid(), row.read<int>('id')],
          );
        }
        await customStatement(
          'CREATE UNIQUE INDEX IF NOT EXISTS habits_habit_uuid ON habits (habit_uuid)',
        );
      }
      if (from < 11) {
        if (from >= 3) {
          await migrator.addColumn(preferences, preferences.homeHabitOrder);
        }
        await migrator.createTable(widgetOperations);
      }
      if (from < 12 && from >= 3) {
        await migrator.addColumn(preferences, preferences.homeStorageOrder);
      }
    },
  );
}

QueryExecutor openAppDatabase() => LocalDatabaseRuntime.instance.executor;
