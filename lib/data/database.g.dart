// GENERATED CODE - DO NOT MODIFY BY HAND

part of 'database.dart';

// ignore_for_file: type=lint
class $CategoriesTable extends Categories
    with TableInfo<$CategoriesTable, Category> {
  @override
  final GeneratedDatabase attachedDatabase;
  final String? _alias;
  $CategoriesTable(this.attachedDatabase, [this._alias]);
  static const VerificationMeta _idMeta = const VerificationMeta('id');
  @override
  late final GeneratedColumn<int> id = GeneratedColumn<int>(
    'id',
    aliasedName,
    false,
    hasAutoIncrement: true,
    type: DriftSqlType.int,
    requiredDuringInsert: false,
    defaultConstraints: GeneratedColumn.constraintIsAlways(
      'PRIMARY KEY AUTOINCREMENT',
    ),
  );
  static const VerificationMeta _nameMeta = const VerificationMeta('name');
  @override
  late final GeneratedColumn<String> name = GeneratedColumn<String>(
    'name',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _sortOrderMeta = const VerificationMeta(
    'sortOrder',
  );
  @override
  late final GeneratedColumn<int> sortOrder = GeneratedColumn<int>(
    'sort_order',
    aliasedName,
    false,
    type: DriftSqlType.int,
    requiredDuringInsert: false,
    defaultValue: const Constant(0),
  );
  @override
  List<GeneratedColumn> get $columns => [id, name, sortOrder];
  @override
  String get aliasedName => _alias ?? actualTableName;
  @override
  String get actualTableName => $name;
  static const String $name = 'categories';
  @override
  VerificationContext validateIntegrity(
    Insertable<Category> instance, {
    bool isInserting = false,
  }) {
    final context = VerificationContext();
    final data = instance.toColumns(true);
    if (data.containsKey('id')) {
      context.handle(_idMeta, id.isAcceptableOrUnknown(data['id']!, _idMeta));
    }
    if (data.containsKey('name')) {
      context.handle(
        _nameMeta,
        name.isAcceptableOrUnknown(data['name']!, _nameMeta),
      );
    } else if (isInserting) {
      context.missing(_nameMeta);
    }
    if (data.containsKey('sort_order')) {
      context.handle(
        _sortOrderMeta,
        sortOrder.isAcceptableOrUnknown(data['sort_order']!, _sortOrderMeta),
      );
    }
    return context;
  }

  @override
  Set<GeneratedColumn> get $primaryKey => {id};
  @override
  Category map(Map<String, dynamic> data, {String? tablePrefix}) {
    final effectivePrefix = tablePrefix != null ? '$tablePrefix.' : '';
    return Category(
      id: attachedDatabase.typeMapping.read(
        DriftSqlType.int,
        data['${effectivePrefix}id'],
      )!,
      name: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}name'],
      )!,
      sortOrder: attachedDatabase.typeMapping.read(
        DriftSqlType.int,
        data['${effectivePrefix}sort_order'],
      )!,
    );
  }

  @override
  $CategoriesTable createAlias(String alias) {
    return $CategoriesTable(attachedDatabase, alias);
  }
}

class Category extends DataClass implements Insertable<Category> {
  final int id;
  final String name;
  final int sortOrder;
  const Category({
    required this.id,
    required this.name,
    required this.sortOrder,
  });
  @override
  Map<String, Expression> toColumns(bool nullToAbsent) {
    final map = <String, Expression>{};
    map['id'] = Variable<int>(id);
    map['name'] = Variable<String>(name);
    map['sort_order'] = Variable<int>(sortOrder);
    return map;
  }

  CategoriesCompanion toCompanion(bool nullToAbsent) {
    return CategoriesCompanion(
      id: Value(id),
      name: Value(name),
      sortOrder: Value(sortOrder),
    );
  }

  factory Category.fromJson(
    Map<String, dynamic> json, {
    ValueSerializer? serializer,
  }) {
    serializer ??= driftRuntimeOptions.defaultSerializer;
    return Category(
      id: serializer.fromJson<int>(json['id']),
      name: serializer.fromJson<String>(json['name']),
      sortOrder: serializer.fromJson<int>(json['sortOrder']),
    );
  }
  @override
  Map<String, dynamic> toJson({ValueSerializer? serializer}) {
    serializer ??= driftRuntimeOptions.defaultSerializer;
    return <String, dynamic>{
      'id': serializer.toJson<int>(id),
      'name': serializer.toJson<String>(name),
      'sortOrder': serializer.toJson<int>(sortOrder),
    };
  }

  Category copyWith({int? id, String? name, int? sortOrder}) => Category(
    id: id ?? this.id,
    name: name ?? this.name,
    sortOrder: sortOrder ?? this.sortOrder,
  );
  Category copyWithCompanion(CategoriesCompanion data) {
    return Category(
      id: data.id.present ? data.id.value : this.id,
      name: data.name.present ? data.name.value : this.name,
      sortOrder: data.sortOrder.present ? data.sortOrder.value : this.sortOrder,
    );
  }

  @override
  String toString() {
    return (StringBuffer('Category(')
          ..write('id: $id, ')
          ..write('name: $name, ')
          ..write('sortOrder: $sortOrder')
          ..write(')'))
        .toString();
  }

  @override
  int get hashCode => Object.hash(id, name, sortOrder);
  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      (other is Category &&
          other.id == this.id &&
          other.name == this.name &&
          other.sortOrder == this.sortOrder);
}

class CategoriesCompanion extends UpdateCompanion<Category> {
  final Value<int> id;
  final Value<String> name;
  final Value<int> sortOrder;
  const CategoriesCompanion({
    this.id = const Value.absent(),
    this.name = const Value.absent(),
    this.sortOrder = const Value.absent(),
  });
  CategoriesCompanion.insert({
    this.id = const Value.absent(),
    required String name,
    this.sortOrder = const Value.absent(),
  }) : name = Value(name);
  static Insertable<Category> custom({
    Expression<int>? id,
    Expression<String>? name,
    Expression<int>? sortOrder,
  }) {
    return RawValuesInsertable({
      if (id != null) 'id': id,
      if (name != null) 'name': name,
      if (sortOrder != null) 'sort_order': sortOrder,
    });
  }

  CategoriesCompanion copyWith({
    Value<int>? id,
    Value<String>? name,
    Value<int>? sortOrder,
  }) {
    return CategoriesCompanion(
      id: id ?? this.id,
      name: name ?? this.name,
      sortOrder: sortOrder ?? this.sortOrder,
    );
  }

  @override
  Map<String, Expression> toColumns(bool nullToAbsent) {
    final map = <String, Expression>{};
    if (id.present) {
      map['id'] = Variable<int>(id.value);
    }
    if (name.present) {
      map['name'] = Variable<String>(name.value);
    }
    if (sortOrder.present) {
      map['sort_order'] = Variable<int>(sortOrder.value);
    }
    return map;
  }

  @override
  String toString() {
    return (StringBuffer('CategoriesCompanion(')
          ..write('id: $id, ')
          ..write('name: $name, ')
          ..write('sortOrder: $sortOrder')
          ..write(')'))
        .toString();
  }
}

class $HabitsTable extends Habits with TableInfo<$HabitsTable, Habit> {
  @override
  final GeneratedDatabase attachedDatabase;
  final String? _alias;
  $HabitsTable(this.attachedDatabase, [this._alias]);
  static const VerificationMeta _idMeta = const VerificationMeta('id');
  @override
  late final GeneratedColumn<int> id = GeneratedColumn<int>(
    'id',
    aliasedName,
    false,
    hasAutoIncrement: true,
    type: DriftSqlType.int,
    requiredDuringInsert: false,
    defaultConstraints: GeneratedColumn.constraintIsAlways(
      'PRIMARY KEY AUTOINCREMENT',
    ),
  );
  static const VerificationMeta _nameMeta = const VerificationMeta('name');
  @override
  late final GeneratedColumn<String> name = GeneratedColumn<String>(
    'name',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _descriptionMeta = const VerificationMeta(
    'description',
  );
  @override
  late final GeneratedColumn<String> description = GeneratedColumn<String>(
    'description',
    aliasedName,
    true,
    type: DriftSqlType.string,
    requiredDuringInsert: false,
  );
  static const VerificationMeta _emojiMeta = const VerificationMeta('emoji');
  @override
  late final GeneratedColumn<String> emoji = GeneratedColumn<String>(
    'emoji',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: false,
    defaultValue: const Constant('⭐'),
  );
  static const VerificationMeta _colorMeta = const VerificationMeta('color');
  @override
  late final GeneratedColumn<int> color = GeneratedColumn<int>(
    'color',
    aliasedName,
    false,
    type: DriftSqlType.int,
    requiredDuringInsert: false,
    defaultValue: const Constant(0xA76F54),
  );
  static const VerificationMeta _dailyTargetMeta = const VerificationMeta(
    'dailyTarget',
  );
  @override
  late final GeneratedColumn<int> dailyTarget = GeneratedColumn<int>(
    'daily_target',
    aliasedName,
    false,
    type: DriftSqlType.int,
    requiredDuringInsert: false,
    defaultValue: const Constant(1),
  );
  static const VerificationMeta _periodKindMeta = const VerificationMeta(
    'periodKind',
  );
  @override
  late final GeneratedColumn<String> periodKind = GeneratedColumn<String>(
    'period_kind',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: false,
    defaultValue: const Constant(''),
  );
  static const VerificationMeta _periodTargetMeta = const VerificationMeta(
    'periodTarget',
  );
  @override
  late final GeneratedColumn<int> periodTarget = GeneratedColumn<int>(
    'period_target',
    aliasedName,
    false,
    type: DriftSqlType.int,
    requiredDuringInsert: false,
    defaultValue: const Constant(0),
  );
  static const VerificationMeta _categoryIdMeta = const VerificationMeta(
    'categoryId',
  );
  @override
  late final GeneratedColumn<int> categoryId = GeneratedColumn<int>(
    'category_id',
    aliasedName,
    true,
    type: DriftSqlType.int,
    requiredDuringInsert: false,
    defaultConstraints: GeneratedColumn.constraintIsAlways(
      'REFERENCES categories (id)',
    ),
  );
  static const VerificationMeta _startDayMeta = const VerificationMeta(
    'startDay',
  );
  @override
  late final GeneratedColumn<String> startDay = GeneratedColumn<String>(
    'start_day',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: false,
    defaultValue: const Constant(''),
  );
  static const VerificationMeta _endDayMeta = const VerificationMeta('endDay');
  @override
  late final GeneratedColumn<String> endDay = GeneratedColumn<String>(
    'end_day',
    aliasedName,
    true,
    type: DriftSqlType.string,
    requiredDuringInsert: false,
  );
  static const VerificationMeta _archivedMeta = const VerificationMeta(
    'archived',
  );
  @override
  late final GeneratedColumn<bool> archived = GeneratedColumn<bool>(
    'archived',
    aliasedName,
    false,
    type: DriftSqlType.bool,
    requiredDuringInsert: false,
    defaultConstraints: GeneratedColumn.constraintIsAlways(
      'CHECK ("archived" IN (0, 1))',
    ),
    defaultValue: const Constant(false),
  );
  static const VerificationMeta _createdAtMeta = const VerificationMeta(
    'createdAt',
  );
  @override
  late final GeneratedColumn<DateTime> createdAt = GeneratedColumn<DateTime>(
    'created_at',
    aliasedName,
    false,
    type: DriftSqlType.dateTime,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _habitUuidMeta = const VerificationMeta(
    'habitUuid',
  );
  @override
  late final GeneratedColumn<String> habitUuid = GeneratedColumn<String>(
    'habit_uuid',
    aliasedName,
    true,
    type: DriftSqlType.string,
    requiredDuringInsert: false,
  );
  @override
  List<GeneratedColumn> get $columns => [
    id,
    name,
    description,
    emoji,
    color,
    dailyTarget,
    periodKind,
    periodTarget,
    categoryId,
    startDay,
    endDay,
    archived,
    createdAt,
    habitUuid,
  ];
  @override
  String get aliasedName => _alias ?? actualTableName;
  @override
  String get actualTableName => $name;
  static const String $name = 'habits';
  @override
  VerificationContext validateIntegrity(
    Insertable<Habit> instance, {
    bool isInserting = false,
  }) {
    final context = VerificationContext();
    final data = instance.toColumns(true);
    if (data.containsKey('id')) {
      context.handle(_idMeta, id.isAcceptableOrUnknown(data['id']!, _idMeta));
    }
    if (data.containsKey('name')) {
      context.handle(
        _nameMeta,
        name.isAcceptableOrUnknown(data['name']!, _nameMeta),
      );
    } else if (isInserting) {
      context.missing(_nameMeta);
    }
    if (data.containsKey('description')) {
      context.handle(
        _descriptionMeta,
        description.isAcceptableOrUnknown(
          data['description']!,
          _descriptionMeta,
        ),
      );
    }
    if (data.containsKey('emoji')) {
      context.handle(
        _emojiMeta,
        emoji.isAcceptableOrUnknown(data['emoji']!, _emojiMeta),
      );
    }
    if (data.containsKey('color')) {
      context.handle(
        _colorMeta,
        color.isAcceptableOrUnknown(data['color']!, _colorMeta),
      );
    }
    if (data.containsKey('daily_target')) {
      context.handle(
        _dailyTargetMeta,
        dailyTarget.isAcceptableOrUnknown(
          data['daily_target']!,
          _dailyTargetMeta,
        ),
      );
    }
    if (data.containsKey('period_kind')) {
      context.handle(
        _periodKindMeta,
        periodKind.isAcceptableOrUnknown(data['period_kind']!, _periodKindMeta),
      );
    }
    if (data.containsKey('period_target')) {
      context.handle(
        _periodTargetMeta,
        periodTarget.isAcceptableOrUnknown(
          data['period_target']!,
          _periodTargetMeta,
        ),
      );
    }
    if (data.containsKey('category_id')) {
      context.handle(
        _categoryIdMeta,
        categoryId.isAcceptableOrUnknown(data['category_id']!, _categoryIdMeta),
      );
    }
    if (data.containsKey('start_day')) {
      context.handle(
        _startDayMeta,
        startDay.isAcceptableOrUnknown(data['start_day']!, _startDayMeta),
      );
    }
    if (data.containsKey('end_day')) {
      context.handle(
        _endDayMeta,
        endDay.isAcceptableOrUnknown(data['end_day']!, _endDayMeta),
      );
    }
    if (data.containsKey('archived')) {
      context.handle(
        _archivedMeta,
        archived.isAcceptableOrUnknown(data['archived']!, _archivedMeta),
      );
    }
    if (data.containsKey('created_at')) {
      context.handle(
        _createdAtMeta,
        createdAt.isAcceptableOrUnknown(data['created_at']!, _createdAtMeta),
      );
    } else if (isInserting) {
      context.missing(_createdAtMeta);
    }
    if (data.containsKey('habit_uuid')) {
      context.handle(
        _habitUuidMeta,
        habitUuid.isAcceptableOrUnknown(data['habit_uuid']!, _habitUuidMeta),
      );
    }
    return context;
  }

  @override
  Set<GeneratedColumn> get $primaryKey => {id};
  @override
  Habit map(Map<String, dynamic> data, {String? tablePrefix}) {
    final effectivePrefix = tablePrefix != null ? '$tablePrefix.' : '';
    return Habit(
      id: attachedDatabase.typeMapping.read(
        DriftSqlType.int,
        data['${effectivePrefix}id'],
      )!,
      name: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}name'],
      )!,
      description: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}description'],
      ),
      emoji: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}emoji'],
      )!,
      color: attachedDatabase.typeMapping.read(
        DriftSqlType.int,
        data['${effectivePrefix}color'],
      )!,
      dailyTarget: attachedDatabase.typeMapping.read(
        DriftSqlType.int,
        data['${effectivePrefix}daily_target'],
      )!,
      periodKind: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}period_kind'],
      )!,
      periodTarget: attachedDatabase.typeMapping.read(
        DriftSqlType.int,
        data['${effectivePrefix}period_target'],
      )!,
      categoryId: attachedDatabase.typeMapping.read(
        DriftSqlType.int,
        data['${effectivePrefix}category_id'],
      ),
      startDay: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}start_day'],
      )!,
      endDay: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}end_day'],
      ),
      archived: attachedDatabase.typeMapping.read(
        DriftSqlType.bool,
        data['${effectivePrefix}archived'],
      )!,
      createdAt: attachedDatabase.typeMapping.read(
        DriftSqlType.dateTime,
        data['${effectivePrefix}created_at'],
      )!,
      habitUuid: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}habit_uuid'],
      ),
    );
  }

  @override
  $HabitsTable createAlias(String alias) {
    return $HabitsTable(attachedDatabase, alias);
  }
}

class Habit extends DataClass implements Insertable<Habit> {
  final int id;
  final String name;
  final String? description;
  final String emoji;
  final int color;
  final int dailyTarget;
  final String periodKind;
  final int periodTarget;
  final int? categoryId;
  final String startDay;
  final String? endDay;
  final bool archived;
  final DateTime createdAt;
  final String? habitUuid;
  const Habit({
    required this.id,
    required this.name,
    this.description,
    required this.emoji,
    required this.color,
    required this.dailyTarget,
    required this.periodKind,
    required this.periodTarget,
    this.categoryId,
    required this.startDay,
    this.endDay,
    required this.archived,
    required this.createdAt,
    this.habitUuid,
  });
  @override
  Map<String, Expression> toColumns(bool nullToAbsent) {
    final map = <String, Expression>{};
    map['id'] = Variable<int>(id);
    map['name'] = Variable<String>(name);
    if (!nullToAbsent || description != null) {
      map['description'] = Variable<String>(description);
    }
    map['emoji'] = Variable<String>(emoji);
    map['color'] = Variable<int>(color);
    map['daily_target'] = Variable<int>(dailyTarget);
    map['period_kind'] = Variable<String>(periodKind);
    map['period_target'] = Variable<int>(periodTarget);
    if (!nullToAbsent || categoryId != null) {
      map['category_id'] = Variable<int>(categoryId);
    }
    map['start_day'] = Variable<String>(startDay);
    if (!nullToAbsent || endDay != null) {
      map['end_day'] = Variable<String>(endDay);
    }
    map['archived'] = Variable<bool>(archived);
    map['created_at'] = Variable<DateTime>(createdAt);
    if (!nullToAbsent || habitUuid != null) {
      map['habit_uuid'] = Variable<String>(habitUuid);
    }
    return map;
  }

  HabitsCompanion toCompanion(bool nullToAbsent) {
    return HabitsCompanion(
      id: Value(id),
      name: Value(name),
      description: description == null && nullToAbsent
          ? const Value.absent()
          : Value(description),
      emoji: Value(emoji),
      color: Value(color),
      dailyTarget: Value(dailyTarget),
      periodKind: Value(periodKind),
      periodTarget: Value(periodTarget),
      categoryId: categoryId == null && nullToAbsent
          ? const Value.absent()
          : Value(categoryId),
      startDay: Value(startDay),
      endDay: endDay == null && nullToAbsent
          ? const Value.absent()
          : Value(endDay),
      archived: Value(archived),
      createdAt: Value(createdAt),
      habitUuid: habitUuid == null && nullToAbsent
          ? const Value.absent()
          : Value(habitUuid),
    );
  }

  factory Habit.fromJson(
    Map<String, dynamic> json, {
    ValueSerializer? serializer,
  }) {
    serializer ??= driftRuntimeOptions.defaultSerializer;
    return Habit(
      id: serializer.fromJson<int>(json['id']),
      name: serializer.fromJson<String>(json['name']),
      description: serializer.fromJson<String?>(json['description']),
      emoji: serializer.fromJson<String>(json['emoji']),
      color: serializer.fromJson<int>(json['color']),
      dailyTarget: serializer.fromJson<int>(json['dailyTarget']),
      periodKind: serializer.fromJson<String>(json['periodKind']),
      periodTarget: serializer.fromJson<int>(json['periodTarget']),
      categoryId: serializer.fromJson<int?>(json['categoryId']),
      startDay: serializer.fromJson<String>(json['startDay']),
      endDay: serializer.fromJson<String?>(json['endDay']),
      archived: serializer.fromJson<bool>(json['archived']),
      createdAt: serializer.fromJson<DateTime>(json['createdAt']),
      habitUuid: serializer.fromJson<String?>(json['habitUuid']),
    );
  }
  @override
  Map<String, dynamic> toJson({ValueSerializer? serializer}) {
    serializer ??= driftRuntimeOptions.defaultSerializer;
    return <String, dynamic>{
      'id': serializer.toJson<int>(id),
      'name': serializer.toJson<String>(name),
      'description': serializer.toJson<String?>(description),
      'emoji': serializer.toJson<String>(emoji),
      'color': serializer.toJson<int>(color),
      'dailyTarget': serializer.toJson<int>(dailyTarget),
      'periodKind': serializer.toJson<String>(periodKind),
      'periodTarget': serializer.toJson<int>(periodTarget),
      'categoryId': serializer.toJson<int?>(categoryId),
      'startDay': serializer.toJson<String>(startDay),
      'endDay': serializer.toJson<String?>(endDay),
      'archived': serializer.toJson<bool>(archived),
      'createdAt': serializer.toJson<DateTime>(createdAt),
      'habitUuid': serializer.toJson<String?>(habitUuid),
    };
  }

  Habit copyWith({
    int? id,
    String? name,
    Value<String?> description = const Value.absent(),
    String? emoji,
    int? color,
    int? dailyTarget,
    String? periodKind,
    int? periodTarget,
    Value<int?> categoryId = const Value.absent(),
    String? startDay,
    Value<String?> endDay = const Value.absent(),
    bool? archived,
    DateTime? createdAt,
    Value<String?> habitUuid = const Value.absent(),
  }) => Habit(
    id: id ?? this.id,
    name: name ?? this.name,
    description: description.present ? description.value : this.description,
    emoji: emoji ?? this.emoji,
    color: color ?? this.color,
    dailyTarget: dailyTarget ?? this.dailyTarget,
    periodKind: periodKind ?? this.periodKind,
    periodTarget: periodTarget ?? this.periodTarget,
    categoryId: categoryId.present ? categoryId.value : this.categoryId,
    startDay: startDay ?? this.startDay,
    endDay: endDay.present ? endDay.value : this.endDay,
    archived: archived ?? this.archived,
    createdAt: createdAt ?? this.createdAt,
    habitUuid: habitUuid.present ? habitUuid.value : this.habitUuid,
  );
  Habit copyWithCompanion(HabitsCompanion data) {
    return Habit(
      id: data.id.present ? data.id.value : this.id,
      name: data.name.present ? data.name.value : this.name,
      description: data.description.present
          ? data.description.value
          : this.description,
      emoji: data.emoji.present ? data.emoji.value : this.emoji,
      color: data.color.present ? data.color.value : this.color,
      dailyTarget: data.dailyTarget.present
          ? data.dailyTarget.value
          : this.dailyTarget,
      periodKind: data.periodKind.present
          ? data.periodKind.value
          : this.periodKind,
      periodTarget: data.periodTarget.present
          ? data.periodTarget.value
          : this.periodTarget,
      categoryId: data.categoryId.present
          ? data.categoryId.value
          : this.categoryId,
      startDay: data.startDay.present ? data.startDay.value : this.startDay,
      endDay: data.endDay.present ? data.endDay.value : this.endDay,
      archived: data.archived.present ? data.archived.value : this.archived,
      createdAt: data.createdAt.present ? data.createdAt.value : this.createdAt,
      habitUuid: data.habitUuid.present ? data.habitUuid.value : this.habitUuid,
    );
  }

  @override
  String toString() {
    return (StringBuffer('Habit(')
          ..write('id: $id, ')
          ..write('name: $name, ')
          ..write('description: $description, ')
          ..write('emoji: $emoji, ')
          ..write('color: $color, ')
          ..write('dailyTarget: $dailyTarget, ')
          ..write('periodKind: $periodKind, ')
          ..write('periodTarget: $periodTarget, ')
          ..write('categoryId: $categoryId, ')
          ..write('startDay: $startDay, ')
          ..write('endDay: $endDay, ')
          ..write('archived: $archived, ')
          ..write('createdAt: $createdAt, ')
          ..write('habitUuid: $habitUuid')
          ..write(')'))
        .toString();
  }

  @override
  int get hashCode => Object.hash(
    id,
    name,
    description,
    emoji,
    color,
    dailyTarget,
    periodKind,
    periodTarget,
    categoryId,
    startDay,
    endDay,
    archived,
    createdAt,
    habitUuid,
  );
  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      (other is Habit &&
          other.id == this.id &&
          other.name == this.name &&
          other.description == this.description &&
          other.emoji == this.emoji &&
          other.color == this.color &&
          other.dailyTarget == this.dailyTarget &&
          other.periodKind == this.periodKind &&
          other.periodTarget == this.periodTarget &&
          other.categoryId == this.categoryId &&
          other.startDay == this.startDay &&
          other.endDay == this.endDay &&
          other.archived == this.archived &&
          other.createdAt == this.createdAt &&
          other.habitUuid == this.habitUuid);
}

class HabitsCompanion extends UpdateCompanion<Habit> {
  final Value<int> id;
  final Value<String> name;
  final Value<String?> description;
  final Value<String> emoji;
  final Value<int> color;
  final Value<int> dailyTarget;
  final Value<String> periodKind;
  final Value<int> periodTarget;
  final Value<int?> categoryId;
  final Value<String> startDay;
  final Value<String?> endDay;
  final Value<bool> archived;
  final Value<DateTime> createdAt;
  final Value<String?> habitUuid;
  const HabitsCompanion({
    this.id = const Value.absent(),
    this.name = const Value.absent(),
    this.description = const Value.absent(),
    this.emoji = const Value.absent(),
    this.color = const Value.absent(),
    this.dailyTarget = const Value.absent(),
    this.periodKind = const Value.absent(),
    this.periodTarget = const Value.absent(),
    this.categoryId = const Value.absent(),
    this.startDay = const Value.absent(),
    this.endDay = const Value.absent(),
    this.archived = const Value.absent(),
    this.createdAt = const Value.absent(),
    this.habitUuid = const Value.absent(),
  });
  HabitsCompanion.insert({
    this.id = const Value.absent(),
    required String name,
    this.description = const Value.absent(),
    this.emoji = const Value.absent(),
    this.color = const Value.absent(),
    this.dailyTarget = const Value.absent(),
    this.periodKind = const Value.absent(),
    this.periodTarget = const Value.absent(),
    this.categoryId = const Value.absent(),
    this.startDay = const Value.absent(),
    this.endDay = const Value.absent(),
    this.archived = const Value.absent(),
    required DateTime createdAt,
    this.habitUuid = const Value.absent(),
  }) : name = Value(name),
       createdAt = Value(createdAt);
  static Insertable<Habit> custom({
    Expression<int>? id,
    Expression<String>? name,
    Expression<String>? description,
    Expression<String>? emoji,
    Expression<int>? color,
    Expression<int>? dailyTarget,
    Expression<String>? periodKind,
    Expression<int>? periodTarget,
    Expression<int>? categoryId,
    Expression<String>? startDay,
    Expression<String>? endDay,
    Expression<bool>? archived,
    Expression<DateTime>? createdAt,
    Expression<String>? habitUuid,
  }) {
    return RawValuesInsertable({
      if (id != null) 'id': id,
      if (name != null) 'name': name,
      if (description != null) 'description': description,
      if (emoji != null) 'emoji': emoji,
      if (color != null) 'color': color,
      if (dailyTarget != null) 'daily_target': dailyTarget,
      if (periodKind != null) 'period_kind': periodKind,
      if (periodTarget != null) 'period_target': periodTarget,
      if (categoryId != null) 'category_id': categoryId,
      if (startDay != null) 'start_day': startDay,
      if (endDay != null) 'end_day': endDay,
      if (archived != null) 'archived': archived,
      if (createdAt != null) 'created_at': createdAt,
      if (habitUuid != null) 'habit_uuid': habitUuid,
    });
  }

  HabitsCompanion copyWith({
    Value<int>? id,
    Value<String>? name,
    Value<String?>? description,
    Value<String>? emoji,
    Value<int>? color,
    Value<int>? dailyTarget,
    Value<String>? periodKind,
    Value<int>? periodTarget,
    Value<int?>? categoryId,
    Value<String>? startDay,
    Value<String?>? endDay,
    Value<bool>? archived,
    Value<DateTime>? createdAt,
    Value<String?>? habitUuid,
  }) {
    return HabitsCompanion(
      id: id ?? this.id,
      name: name ?? this.name,
      description: description ?? this.description,
      emoji: emoji ?? this.emoji,
      color: color ?? this.color,
      dailyTarget: dailyTarget ?? this.dailyTarget,
      periodKind: periodKind ?? this.periodKind,
      periodTarget: periodTarget ?? this.periodTarget,
      categoryId: categoryId ?? this.categoryId,
      startDay: startDay ?? this.startDay,
      endDay: endDay ?? this.endDay,
      archived: archived ?? this.archived,
      createdAt: createdAt ?? this.createdAt,
      habitUuid: habitUuid ?? this.habitUuid,
    );
  }

  @override
  Map<String, Expression> toColumns(bool nullToAbsent) {
    final map = <String, Expression>{};
    if (id.present) {
      map['id'] = Variable<int>(id.value);
    }
    if (name.present) {
      map['name'] = Variable<String>(name.value);
    }
    if (description.present) {
      map['description'] = Variable<String>(description.value);
    }
    if (emoji.present) {
      map['emoji'] = Variable<String>(emoji.value);
    }
    if (color.present) {
      map['color'] = Variable<int>(color.value);
    }
    if (dailyTarget.present) {
      map['daily_target'] = Variable<int>(dailyTarget.value);
    }
    if (periodKind.present) {
      map['period_kind'] = Variable<String>(periodKind.value);
    }
    if (periodTarget.present) {
      map['period_target'] = Variable<int>(periodTarget.value);
    }
    if (categoryId.present) {
      map['category_id'] = Variable<int>(categoryId.value);
    }
    if (startDay.present) {
      map['start_day'] = Variable<String>(startDay.value);
    }
    if (endDay.present) {
      map['end_day'] = Variable<String>(endDay.value);
    }
    if (archived.present) {
      map['archived'] = Variable<bool>(archived.value);
    }
    if (createdAt.present) {
      map['created_at'] = Variable<DateTime>(createdAt.value);
    }
    if (habitUuid.present) {
      map['habit_uuid'] = Variable<String>(habitUuid.value);
    }
    return map;
  }

  @override
  String toString() {
    return (StringBuffer('HabitsCompanion(')
          ..write('id: $id, ')
          ..write('name: $name, ')
          ..write('description: $description, ')
          ..write('emoji: $emoji, ')
          ..write('color: $color, ')
          ..write('dailyTarget: $dailyTarget, ')
          ..write('periodKind: $periodKind, ')
          ..write('periodTarget: $periodTarget, ')
          ..write('categoryId: $categoryId, ')
          ..write('startDay: $startDay, ')
          ..write('endDay: $endDay, ')
          ..write('archived: $archived, ')
          ..write('createdAt: $createdAt, ')
          ..write('habitUuid: $habitUuid')
          ..write(')'))
        .toString();
  }
}

class $ChecksTable extends Checks with TableInfo<$ChecksTable, Check> {
  @override
  final GeneratedDatabase attachedDatabase;
  final String? _alias;
  $ChecksTable(this.attachedDatabase, [this._alias]);
  static const VerificationMeta _idMeta = const VerificationMeta('id');
  @override
  late final GeneratedColumn<int> id = GeneratedColumn<int>(
    'id',
    aliasedName,
    false,
    hasAutoIncrement: true,
    type: DriftSqlType.int,
    requiredDuringInsert: false,
    defaultConstraints: GeneratedColumn.constraintIsAlways(
      'PRIMARY KEY AUTOINCREMENT',
    ),
  );
  static const VerificationMeta _habitIdMeta = const VerificationMeta(
    'habitId',
  );
  @override
  late final GeneratedColumn<int> habitId = GeneratedColumn<int>(
    'habit_id',
    aliasedName,
    false,
    type: DriftSqlType.int,
    requiredDuringInsert: true,
    defaultConstraints: GeneratedColumn.constraintIsAlways(
      'REFERENCES habits (id)',
    ),
  );
  static const VerificationMeta _dayKeyMeta = const VerificationMeta('dayKey');
  @override
  late final GeneratedColumn<String> dayKey = GeneratedColumn<String>(
    'day_key',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _countMeta = const VerificationMeta('count');
  @override
  late final GeneratedColumn<int> count = GeneratedColumn<int>(
    'count',
    aliasedName,
    false,
    type: DriftSqlType.int,
    requiredDuringInsert: true,
  );
  @override
  List<GeneratedColumn> get $columns => [id, habitId, dayKey, count];
  @override
  String get aliasedName => _alias ?? actualTableName;
  @override
  String get actualTableName => $name;
  static const String $name = 'checks';
  @override
  VerificationContext validateIntegrity(
    Insertable<Check> instance, {
    bool isInserting = false,
  }) {
    final context = VerificationContext();
    final data = instance.toColumns(true);
    if (data.containsKey('id')) {
      context.handle(_idMeta, id.isAcceptableOrUnknown(data['id']!, _idMeta));
    }
    if (data.containsKey('habit_id')) {
      context.handle(
        _habitIdMeta,
        habitId.isAcceptableOrUnknown(data['habit_id']!, _habitIdMeta),
      );
    } else if (isInserting) {
      context.missing(_habitIdMeta);
    }
    if (data.containsKey('day_key')) {
      context.handle(
        _dayKeyMeta,
        dayKey.isAcceptableOrUnknown(data['day_key']!, _dayKeyMeta),
      );
    } else if (isInserting) {
      context.missing(_dayKeyMeta);
    }
    if (data.containsKey('count')) {
      context.handle(
        _countMeta,
        count.isAcceptableOrUnknown(data['count']!, _countMeta),
      );
    } else if (isInserting) {
      context.missing(_countMeta);
    }
    return context;
  }

  @override
  Set<GeneratedColumn> get $primaryKey => {id};
  @override
  List<Set<GeneratedColumn>> get uniqueKeys => [
    {habitId, dayKey},
  ];
  @override
  Check map(Map<String, dynamic> data, {String? tablePrefix}) {
    final effectivePrefix = tablePrefix != null ? '$tablePrefix.' : '';
    return Check(
      id: attachedDatabase.typeMapping.read(
        DriftSqlType.int,
        data['${effectivePrefix}id'],
      )!,
      habitId: attachedDatabase.typeMapping.read(
        DriftSqlType.int,
        data['${effectivePrefix}habit_id'],
      )!,
      dayKey: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}day_key'],
      )!,
      count: attachedDatabase.typeMapping.read(
        DriftSqlType.int,
        data['${effectivePrefix}count'],
      )!,
    );
  }

  @override
  $ChecksTable createAlias(String alias) {
    return $ChecksTable(attachedDatabase, alias);
  }
}

class Check extends DataClass implements Insertable<Check> {
  final int id;
  final int habitId;
  final String dayKey;
  final int count;
  const Check({
    required this.id,
    required this.habitId,
    required this.dayKey,
    required this.count,
  });
  @override
  Map<String, Expression> toColumns(bool nullToAbsent) {
    final map = <String, Expression>{};
    map['id'] = Variable<int>(id);
    map['habit_id'] = Variable<int>(habitId);
    map['day_key'] = Variable<String>(dayKey);
    map['count'] = Variable<int>(count);
    return map;
  }

  ChecksCompanion toCompanion(bool nullToAbsent) {
    return ChecksCompanion(
      id: Value(id),
      habitId: Value(habitId),
      dayKey: Value(dayKey),
      count: Value(count),
    );
  }

  factory Check.fromJson(
    Map<String, dynamic> json, {
    ValueSerializer? serializer,
  }) {
    serializer ??= driftRuntimeOptions.defaultSerializer;
    return Check(
      id: serializer.fromJson<int>(json['id']),
      habitId: serializer.fromJson<int>(json['habitId']),
      dayKey: serializer.fromJson<String>(json['dayKey']),
      count: serializer.fromJson<int>(json['count']),
    );
  }
  @override
  Map<String, dynamic> toJson({ValueSerializer? serializer}) {
    serializer ??= driftRuntimeOptions.defaultSerializer;
    return <String, dynamic>{
      'id': serializer.toJson<int>(id),
      'habitId': serializer.toJson<int>(habitId),
      'dayKey': serializer.toJson<String>(dayKey),
      'count': serializer.toJson<int>(count),
    };
  }

  Check copyWith({int? id, int? habitId, String? dayKey, int? count}) => Check(
    id: id ?? this.id,
    habitId: habitId ?? this.habitId,
    dayKey: dayKey ?? this.dayKey,
    count: count ?? this.count,
  );
  Check copyWithCompanion(ChecksCompanion data) {
    return Check(
      id: data.id.present ? data.id.value : this.id,
      habitId: data.habitId.present ? data.habitId.value : this.habitId,
      dayKey: data.dayKey.present ? data.dayKey.value : this.dayKey,
      count: data.count.present ? data.count.value : this.count,
    );
  }

  @override
  String toString() {
    return (StringBuffer('Check(')
          ..write('id: $id, ')
          ..write('habitId: $habitId, ')
          ..write('dayKey: $dayKey, ')
          ..write('count: $count')
          ..write(')'))
        .toString();
  }

  @override
  int get hashCode => Object.hash(id, habitId, dayKey, count);
  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      (other is Check &&
          other.id == this.id &&
          other.habitId == this.habitId &&
          other.dayKey == this.dayKey &&
          other.count == this.count);
}

class ChecksCompanion extends UpdateCompanion<Check> {
  final Value<int> id;
  final Value<int> habitId;
  final Value<String> dayKey;
  final Value<int> count;
  const ChecksCompanion({
    this.id = const Value.absent(),
    this.habitId = const Value.absent(),
    this.dayKey = const Value.absent(),
    this.count = const Value.absent(),
  });
  ChecksCompanion.insert({
    this.id = const Value.absent(),
    required int habitId,
    required String dayKey,
    required int count,
  }) : habitId = Value(habitId),
       dayKey = Value(dayKey),
       count = Value(count);
  static Insertable<Check> custom({
    Expression<int>? id,
    Expression<int>? habitId,
    Expression<String>? dayKey,
    Expression<int>? count,
  }) {
    return RawValuesInsertable({
      if (id != null) 'id': id,
      if (habitId != null) 'habit_id': habitId,
      if (dayKey != null) 'day_key': dayKey,
      if (count != null) 'count': count,
    });
  }

  ChecksCompanion copyWith({
    Value<int>? id,
    Value<int>? habitId,
    Value<String>? dayKey,
    Value<int>? count,
  }) {
    return ChecksCompanion(
      id: id ?? this.id,
      habitId: habitId ?? this.habitId,
      dayKey: dayKey ?? this.dayKey,
      count: count ?? this.count,
    );
  }

  @override
  Map<String, Expression> toColumns(bool nullToAbsent) {
    final map = <String, Expression>{};
    if (id.present) {
      map['id'] = Variable<int>(id.value);
    }
    if (habitId.present) {
      map['habit_id'] = Variable<int>(habitId.value);
    }
    if (dayKey.present) {
      map['day_key'] = Variable<String>(dayKey.value);
    }
    if (count.present) {
      map['count'] = Variable<int>(count.value);
    }
    return map;
  }

  @override
  String toString() {
    return (StringBuffer('ChecksCompanion(')
          ..write('id: $id, ')
          ..write('habitId: $habitId, ')
          ..write('dayKey: $dayKey, ')
          ..write('count: $count')
          ..write(')'))
        .toString();
  }
}

class $PreferencesTable extends Preferences
    with TableInfo<$PreferencesTable, Preference> {
  @override
  final GeneratedDatabase attachedDatabase;
  final String? _alias;
  $PreferencesTable(this.attachedDatabase, [this._alias]);
  static const VerificationMeta _idMeta = const VerificationMeta('id');
  @override
  late final GeneratedColumn<int> id = GeneratedColumn<int>(
    'id',
    aliasedName,
    false,
    type: DriftSqlType.int,
    requiredDuringInsert: false,
  );
  static const VerificationMeta _weekStartMeta = const VerificationMeta(
    'weekStart',
  );
  @override
  late final GeneratedColumn<int> weekStart = GeneratedColumn<int>(
    'week_start',
    aliasedName,
    false,
    type: DriftSqlType.int,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _cardOrderMeta = const VerificationMeta(
    'cardOrder',
  );
  @override
  late final GeneratedColumn<String> cardOrder = GeneratedColumn<String>(
    'card_order',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: false,
    defaultValue: const Constant(''),
  );
  static const VerificationMeta _showCheckNumbersMeta = const VerificationMeta(
    'showCheckNumbers',
  );
  @override
  late final GeneratedColumn<bool> showCheckNumbers = GeneratedColumn<bool>(
    'show_check_numbers',
    aliasedName,
    false,
    type: DriftSqlType.bool,
    requiredDuringInsert: false,
    defaultConstraints: GeneratedColumn.constraintIsAlways(
      'CHECK ("show_check_numbers" IN (0, 1))',
    ),
    defaultValue: const Constant(true),
  );
  static const VerificationMeta _uiPrefsMeta = const VerificationMeta(
    'uiPrefs',
  );
  @override
  late final GeneratedColumn<String> uiPrefs = GeneratedColumn<String>(
    'ui_prefs',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: false,
    defaultValue: const Constant(''),
  );
  static const VerificationMeta _homeHabitOrderMeta = const VerificationMeta(
    'homeHabitOrder',
  );
  @override
  late final GeneratedColumn<String> homeHabitOrder = GeneratedColumn<String>(
    'home_habit_order',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: false,
    defaultValue: const Constant(''),
  );
  static const VerificationMeta _homeStorageOrderMeta = const VerificationMeta(
    'homeStorageOrder',
  );
  @override
  late final GeneratedColumn<String> homeStorageOrder = GeneratedColumn<String>(
    'home_storage_order',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: false,
    defaultValue: const Constant(''),
  );
  @override
  List<GeneratedColumn> get $columns => [
    id,
    weekStart,
    cardOrder,
    showCheckNumbers,
    uiPrefs,
    homeHabitOrder,
    homeStorageOrder,
  ];
  @override
  String get aliasedName => _alias ?? actualTableName;
  @override
  String get actualTableName => $name;
  static const String $name = 'preferences';
  @override
  VerificationContext validateIntegrity(
    Insertable<Preference> instance, {
    bool isInserting = false,
  }) {
    final context = VerificationContext();
    final data = instance.toColumns(true);
    if (data.containsKey('id')) {
      context.handle(_idMeta, id.isAcceptableOrUnknown(data['id']!, _idMeta));
    }
    if (data.containsKey('week_start')) {
      context.handle(
        _weekStartMeta,
        weekStart.isAcceptableOrUnknown(data['week_start']!, _weekStartMeta),
      );
    } else if (isInserting) {
      context.missing(_weekStartMeta);
    }
    if (data.containsKey('card_order')) {
      context.handle(
        _cardOrderMeta,
        cardOrder.isAcceptableOrUnknown(data['card_order']!, _cardOrderMeta),
      );
    }
    if (data.containsKey('show_check_numbers')) {
      context.handle(
        _showCheckNumbersMeta,
        showCheckNumbers.isAcceptableOrUnknown(
          data['show_check_numbers']!,
          _showCheckNumbersMeta,
        ),
      );
    }
    if (data.containsKey('ui_prefs')) {
      context.handle(
        _uiPrefsMeta,
        uiPrefs.isAcceptableOrUnknown(data['ui_prefs']!, _uiPrefsMeta),
      );
    }
    if (data.containsKey('home_habit_order')) {
      context.handle(
        _homeHabitOrderMeta,
        homeHabitOrder.isAcceptableOrUnknown(
          data['home_habit_order']!,
          _homeHabitOrderMeta,
        ),
      );
    }
    if (data.containsKey('home_storage_order')) {
      context.handle(
        _homeStorageOrderMeta,
        homeStorageOrder.isAcceptableOrUnknown(
          data['home_storage_order']!,
          _homeStorageOrderMeta,
        ),
      );
    }
    return context;
  }

  @override
  Set<GeneratedColumn> get $primaryKey => {id};
  @override
  Preference map(Map<String, dynamic> data, {String? tablePrefix}) {
    final effectivePrefix = tablePrefix != null ? '$tablePrefix.' : '';
    return Preference(
      id: attachedDatabase.typeMapping.read(
        DriftSqlType.int,
        data['${effectivePrefix}id'],
      )!,
      weekStart: attachedDatabase.typeMapping.read(
        DriftSqlType.int,
        data['${effectivePrefix}week_start'],
      )!,
      cardOrder: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}card_order'],
      )!,
      showCheckNumbers: attachedDatabase.typeMapping.read(
        DriftSqlType.bool,
        data['${effectivePrefix}show_check_numbers'],
      )!,
      uiPrefs: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}ui_prefs'],
      )!,
      homeHabitOrder: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}home_habit_order'],
      )!,
      homeStorageOrder: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}home_storage_order'],
      )!,
    );
  }

  @override
  $PreferencesTable createAlias(String alias) {
    return $PreferencesTable(attachedDatabase, alias);
  }
}

class Preference extends DataClass implements Insertable<Preference> {
  final int id;
  final int weekStart;
  final String cardOrder;
  final bool showCheckNumbers;
  final String uiPrefs;
  final String homeHabitOrder;
  final String homeStorageOrder;
  const Preference({
    required this.id,
    required this.weekStart,
    required this.cardOrder,
    required this.showCheckNumbers,
    required this.uiPrefs,
    required this.homeHabitOrder,
    required this.homeStorageOrder,
  });
  @override
  Map<String, Expression> toColumns(bool nullToAbsent) {
    final map = <String, Expression>{};
    map['id'] = Variable<int>(id);
    map['week_start'] = Variable<int>(weekStart);
    map['card_order'] = Variable<String>(cardOrder);
    map['show_check_numbers'] = Variable<bool>(showCheckNumbers);
    map['ui_prefs'] = Variable<String>(uiPrefs);
    map['home_habit_order'] = Variable<String>(homeHabitOrder);
    map['home_storage_order'] = Variable<String>(homeStorageOrder);
    return map;
  }

  PreferencesCompanion toCompanion(bool nullToAbsent) {
    return PreferencesCompanion(
      id: Value(id),
      weekStart: Value(weekStart),
      cardOrder: Value(cardOrder),
      showCheckNumbers: Value(showCheckNumbers),
      uiPrefs: Value(uiPrefs),
      homeHabitOrder: Value(homeHabitOrder),
      homeStorageOrder: Value(homeStorageOrder),
    );
  }

  factory Preference.fromJson(
    Map<String, dynamic> json, {
    ValueSerializer? serializer,
  }) {
    serializer ??= driftRuntimeOptions.defaultSerializer;
    return Preference(
      id: serializer.fromJson<int>(json['id']),
      weekStart: serializer.fromJson<int>(json['weekStart']),
      cardOrder: serializer.fromJson<String>(json['cardOrder']),
      showCheckNumbers: serializer.fromJson<bool>(json['showCheckNumbers']),
      uiPrefs: serializer.fromJson<String>(json['uiPrefs']),
      homeHabitOrder: serializer.fromJson<String>(json['homeHabitOrder']),
      homeStorageOrder: serializer.fromJson<String>(json['homeStorageOrder']),
    );
  }
  @override
  Map<String, dynamic> toJson({ValueSerializer? serializer}) {
    serializer ??= driftRuntimeOptions.defaultSerializer;
    return <String, dynamic>{
      'id': serializer.toJson<int>(id),
      'weekStart': serializer.toJson<int>(weekStart),
      'cardOrder': serializer.toJson<String>(cardOrder),
      'showCheckNumbers': serializer.toJson<bool>(showCheckNumbers),
      'uiPrefs': serializer.toJson<String>(uiPrefs),
      'homeHabitOrder': serializer.toJson<String>(homeHabitOrder),
      'homeStorageOrder': serializer.toJson<String>(homeStorageOrder),
    };
  }

  Preference copyWith({
    int? id,
    int? weekStart,
    String? cardOrder,
    bool? showCheckNumbers,
    String? uiPrefs,
    String? homeHabitOrder,
    String? homeStorageOrder,
  }) => Preference(
    id: id ?? this.id,
    weekStart: weekStart ?? this.weekStart,
    cardOrder: cardOrder ?? this.cardOrder,
    showCheckNumbers: showCheckNumbers ?? this.showCheckNumbers,
    uiPrefs: uiPrefs ?? this.uiPrefs,
    homeHabitOrder: homeHabitOrder ?? this.homeHabitOrder,
    homeStorageOrder: homeStorageOrder ?? this.homeStorageOrder,
  );
  Preference copyWithCompanion(PreferencesCompanion data) {
    return Preference(
      id: data.id.present ? data.id.value : this.id,
      weekStart: data.weekStart.present ? data.weekStart.value : this.weekStart,
      cardOrder: data.cardOrder.present ? data.cardOrder.value : this.cardOrder,
      showCheckNumbers: data.showCheckNumbers.present
          ? data.showCheckNumbers.value
          : this.showCheckNumbers,
      uiPrefs: data.uiPrefs.present ? data.uiPrefs.value : this.uiPrefs,
      homeHabitOrder: data.homeHabitOrder.present
          ? data.homeHabitOrder.value
          : this.homeHabitOrder,
      homeStorageOrder: data.homeStorageOrder.present
          ? data.homeStorageOrder.value
          : this.homeStorageOrder,
    );
  }

  @override
  String toString() {
    return (StringBuffer('Preference(')
          ..write('id: $id, ')
          ..write('weekStart: $weekStart, ')
          ..write('cardOrder: $cardOrder, ')
          ..write('showCheckNumbers: $showCheckNumbers, ')
          ..write('uiPrefs: $uiPrefs, ')
          ..write('homeHabitOrder: $homeHabitOrder, ')
          ..write('homeStorageOrder: $homeStorageOrder')
          ..write(')'))
        .toString();
  }

  @override
  int get hashCode => Object.hash(
    id,
    weekStart,
    cardOrder,
    showCheckNumbers,
    uiPrefs,
    homeHabitOrder,
    homeStorageOrder,
  );
  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      (other is Preference &&
          other.id == this.id &&
          other.weekStart == this.weekStart &&
          other.cardOrder == this.cardOrder &&
          other.showCheckNumbers == this.showCheckNumbers &&
          other.uiPrefs == this.uiPrefs &&
          other.homeHabitOrder == this.homeHabitOrder &&
          other.homeStorageOrder == this.homeStorageOrder);
}

class PreferencesCompanion extends UpdateCompanion<Preference> {
  final Value<int> id;
  final Value<int> weekStart;
  final Value<String> cardOrder;
  final Value<bool> showCheckNumbers;
  final Value<String> uiPrefs;
  final Value<String> homeHabitOrder;
  final Value<String> homeStorageOrder;
  const PreferencesCompanion({
    this.id = const Value.absent(),
    this.weekStart = const Value.absent(),
    this.cardOrder = const Value.absent(),
    this.showCheckNumbers = const Value.absent(),
    this.uiPrefs = const Value.absent(),
    this.homeHabitOrder = const Value.absent(),
    this.homeStorageOrder = const Value.absent(),
  });
  PreferencesCompanion.insert({
    this.id = const Value.absent(),
    required int weekStart,
    this.cardOrder = const Value.absent(),
    this.showCheckNumbers = const Value.absent(),
    this.uiPrefs = const Value.absent(),
    this.homeHabitOrder = const Value.absent(),
    this.homeStorageOrder = const Value.absent(),
  }) : weekStart = Value(weekStart);
  static Insertable<Preference> custom({
    Expression<int>? id,
    Expression<int>? weekStart,
    Expression<String>? cardOrder,
    Expression<bool>? showCheckNumbers,
    Expression<String>? uiPrefs,
    Expression<String>? homeHabitOrder,
    Expression<String>? homeStorageOrder,
  }) {
    return RawValuesInsertable({
      if (id != null) 'id': id,
      if (weekStart != null) 'week_start': weekStart,
      if (cardOrder != null) 'card_order': cardOrder,
      if (showCheckNumbers != null) 'show_check_numbers': showCheckNumbers,
      if (uiPrefs != null) 'ui_prefs': uiPrefs,
      if (homeHabitOrder != null) 'home_habit_order': homeHabitOrder,
      if (homeStorageOrder != null) 'home_storage_order': homeStorageOrder,
    });
  }

  PreferencesCompanion copyWith({
    Value<int>? id,
    Value<int>? weekStart,
    Value<String>? cardOrder,
    Value<bool>? showCheckNumbers,
    Value<String>? uiPrefs,
    Value<String>? homeHabitOrder,
    Value<String>? homeStorageOrder,
  }) {
    return PreferencesCompanion(
      id: id ?? this.id,
      weekStart: weekStart ?? this.weekStart,
      cardOrder: cardOrder ?? this.cardOrder,
      showCheckNumbers: showCheckNumbers ?? this.showCheckNumbers,
      uiPrefs: uiPrefs ?? this.uiPrefs,
      homeHabitOrder: homeHabitOrder ?? this.homeHabitOrder,
      homeStorageOrder: homeStorageOrder ?? this.homeStorageOrder,
    );
  }

  @override
  Map<String, Expression> toColumns(bool nullToAbsent) {
    final map = <String, Expression>{};
    if (id.present) {
      map['id'] = Variable<int>(id.value);
    }
    if (weekStart.present) {
      map['week_start'] = Variable<int>(weekStart.value);
    }
    if (cardOrder.present) {
      map['card_order'] = Variable<String>(cardOrder.value);
    }
    if (showCheckNumbers.present) {
      map['show_check_numbers'] = Variable<bool>(showCheckNumbers.value);
    }
    if (uiPrefs.present) {
      map['ui_prefs'] = Variable<String>(uiPrefs.value);
    }
    if (homeHabitOrder.present) {
      map['home_habit_order'] = Variable<String>(homeHabitOrder.value);
    }
    if (homeStorageOrder.present) {
      map['home_storage_order'] = Variable<String>(homeStorageOrder.value);
    }
    return map;
  }

  @override
  String toString() {
    return (StringBuffer('PreferencesCompanion(')
          ..write('id: $id, ')
          ..write('weekStart: $weekStart, ')
          ..write('cardOrder: $cardOrder, ')
          ..write('showCheckNumbers: $showCheckNumbers, ')
          ..write('uiPrefs: $uiPrefs, ')
          ..write('homeHabitOrder: $homeHabitOrder, ')
          ..write('homeStorageOrder: $homeStorageOrder')
          ..write(')'))
        .toString();
  }
}

class $HabitNotesTable extends HabitNotes
    with TableInfo<$HabitNotesTable, HabitNote> {
  @override
  final GeneratedDatabase attachedDatabase;
  final String? _alias;
  $HabitNotesTable(this.attachedDatabase, [this._alias]);
  static const VerificationMeta _idMeta = const VerificationMeta('id');
  @override
  late final GeneratedColumn<int> id = GeneratedColumn<int>(
    'id',
    aliasedName,
    false,
    hasAutoIncrement: true,
    type: DriftSqlType.int,
    requiredDuringInsert: false,
    defaultConstraints: GeneratedColumn.constraintIsAlways(
      'PRIMARY KEY AUTOINCREMENT',
    ),
  );
  static const VerificationMeta _habitIdMeta = const VerificationMeta(
    'habitId',
  );
  @override
  late final GeneratedColumn<int> habitId = GeneratedColumn<int>(
    'habit_id',
    aliasedName,
    false,
    type: DriftSqlType.int,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _dayKeyMeta = const VerificationMeta('dayKey');
  @override
  late final GeneratedColumn<String> dayKey = GeneratedColumn<String>(
    'day_key',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _bodyMeta = const VerificationMeta('body');
  @override
  late final GeneratedColumn<String> body = GeneratedColumn<String>(
    'body',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: true,
  );
  @override
  List<GeneratedColumn> get $columns => [id, habitId, dayKey, body];
  @override
  String get aliasedName => _alias ?? actualTableName;
  @override
  String get actualTableName => $name;
  static const String $name = 'habit_notes';
  @override
  VerificationContext validateIntegrity(
    Insertable<HabitNote> instance, {
    bool isInserting = false,
  }) {
    final context = VerificationContext();
    final data = instance.toColumns(true);
    if (data.containsKey('id')) {
      context.handle(_idMeta, id.isAcceptableOrUnknown(data['id']!, _idMeta));
    }
    if (data.containsKey('habit_id')) {
      context.handle(
        _habitIdMeta,
        habitId.isAcceptableOrUnknown(data['habit_id']!, _habitIdMeta),
      );
    } else if (isInserting) {
      context.missing(_habitIdMeta);
    }
    if (data.containsKey('day_key')) {
      context.handle(
        _dayKeyMeta,
        dayKey.isAcceptableOrUnknown(data['day_key']!, _dayKeyMeta),
      );
    } else if (isInserting) {
      context.missing(_dayKeyMeta);
    }
    if (data.containsKey('body')) {
      context.handle(
        _bodyMeta,
        body.isAcceptableOrUnknown(data['body']!, _bodyMeta),
      );
    } else if (isInserting) {
      context.missing(_bodyMeta);
    }
    return context;
  }

  @override
  Set<GeneratedColumn> get $primaryKey => {id};
  @override
  HabitNote map(Map<String, dynamic> data, {String? tablePrefix}) {
    final effectivePrefix = tablePrefix != null ? '$tablePrefix.' : '';
    return HabitNote(
      id: attachedDatabase.typeMapping.read(
        DriftSqlType.int,
        data['${effectivePrefix}id'],
      )!,
      habitId: attachedDatabase.typeMapping.read(
        DriftSqlType.int,
        data['${effectivePrefix}habit_id'],
      )!,
      dayKey: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}day_key'],
      )!,
      body: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}body'],
      )!,
    );
  }

  @override
  $HabitNotesTable createAlias(String alias) {
    return $HabitNotesTable(attachedDatabase, alias);
  }
}

class HabitNote extends DataClass implements Insertable<HabitNote> {
  final int id;
  final int habitId;
  final String dayKey;
  final String body;
  const HabitNote({
    required this.id,
    required this.habitId,
    required this.dayKey,
    required this.body,
  });
  @override
  Map<String, Expression> toColumns(bool nullToAbsent) {
    final map = <String, Expression>{};
    map['id'] = Variable<int>(id);
    map['habit_id'] = Variable<int>(habitId);
    map['day_key'] = Variable<String>(dayKey);
    map['body'] = Variable<String>(body);
    return map;
  }

  HabitNotesCompanion toCompanion(bool nullToAbsent) {
    return HabitNotesCompanion(
      id: Value(id),
      habitId: Value(habitId),
      dayKey: Value(dayKey),
      body: Value(body),
    );
  }

  factory HabitNote.fromJson(
    Map<String, dynamic> json, {
    ValueSerializer? serializer,
  }) {
    serializer ??= driftRuntimeOptions.defaultSerializer;
    return HabitNote(
      id: serializer.fromJson<int>(json['id']),
      habitId: serializer.fromJson<int>(json['habitId']),
      dayKey: serializer.fromJson<String>(json['dayKey']),
      body: serializer.fromJson<String>(json['body']),
    );
  }
  @override
  Map<String, dynamic> toJson({ValueSerializer? serializer}) {
    serializer ??= driftRuntimeOptions.defaultSerializer;
    return <String, dynamic>{
      'id': serializer.toJson<int>(id),
      'habitId': serializer.toJson<int>(habitId),
      'dayKey': serializer.toJson<String>(dayKey),
      'body': serializer.toJson<String>(body),
    };
  }

  HabitNote copyWith({int? id, int? habitId, String? dayKey, String? body}) =>
      HabitNote(
        id: id ?? this.id,
        habitId: habitId ?? this.habitId,
        dayKey: dayKey ?? this.dayKey,
        body: body ?? this.body,
      );
  HabitNote copyWithCompanion(HabitNotesCompanion data) {
    return HabitNote(
      id: data.id.present ? data.id.value : this.id,
      habitId: data.habitId.present ? data.habitId.value : this.habitId,
      dayKey: data.dayKey.present ? data.dayKey.value : this.dayKey,
      body: data.body.present ? data.body.value : this.body,
    );
  }

  @override
  String toString() {
    return (StringBuffer('HabitNote(')
          ..write('id: $id, ')
          ..write('habitId: $habitId, ')
          ..write('dayKey: $dayKey, ')
          ..write('body: $body')
          ..write(')'))
        .toString();
  }

  @override
  int get hashCode => Object.hash(id, habitId, dayKey, body);
  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      (other is HabitNote &&
          other.id == this.id &&
          other.habitId == this.habitId &&
          other.dayKey == this.dayKey &&
          other.body == this.body);
}

class HabitNotesCompanion extends UpdateCompanion<HabitNote> {
  final Value<int> id;
  final Value<int> habitId;
  final Value<String> dayKey;
  final Value<String> body;
  const HabitNotesCompanion({
    this.id = const Value.absent(),
    this.habitId = const Value.absent(),
    this.dayKey = const Value.absent(),
    this.body = const Value.absent(),
  });
  HabitNotesCompanion.insert({
    this.id = const Value.absent(),
    required int habitId,
    required String dayKey,
    required String body,
  }) : habitId = Value(habitId),
       dayKey = Value(dayKey),
       body = Value(body);
  static Insertable<HabitNote> custom({
    Expression<int>? id,
    Expression<int>? habitId,
    Expression<String>? dayKey,
    Expression<String>? body,
  }) {
    return RawValuesInsertable({
      if (id != null) 'id': id,
      if (habitId != null) 'habit_id': habitId,
      if (dayKey != null) 'day_key': dayKey,
      if (body != null) 'body': body,
    });
  }

  HabitNotesCompanion copyWith({
    Value<int>? id,
    Value<int>? habitId,
    Value<String>? dayKey,
    Value<String>? body,
  }) {
    return HabitNotesCompanion(
      id: id ?? this.id,
      habitId: habitId ?? this.habitId,
      dayKey: dayKey ?? this.dayKey,
      body: body ?? this.body,
    );
  }

  @override
  Map<String, Expression> toColumns(bool nullToAbsent) {
    final map = <String, Expression>{};
    if (id.present) {
      map['id'] = Variable<int>(id.value);
    }
    if (habitId.present) {
      map['habit_id'] = Variable<int>(habitId.value);
    }
    if (dayKey.present) {
      map['day_key'] = Variable<String>(dayKey.value);
    }
    if (body.present) {
      map['body'] = Variable<String>(body.value);
    }
    return map;
  }

  @override
  String toString() {
    return (StringBuffer('HabitNotesCompanion(')
          ..write('id: $id, ')
          ..write('habitId: $habitId, ')
          ..write('dayKey: $dayKey, ')
          ..write('body: $body')
          ..write(')'))
        .toString();
  }
}

class $WidgetOperationsTable extends WidgetOperations
    with TableInfo<$WidgetOperationsTable, WidgetOperation> {
  @override
  final GeneratedDatabase attachedDatabase;
  final String? _alias;
  $WidgetOperationsTable(this.attachedDatabase, [this._alias]);
  static const VerificationMeta _operationIdMeta = const VerificationMeta(
    'operationId',
  );
  @override
  late final GeneratedColumn<String> operationId = GeneratedColumn<String>(
    'operation_id',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _createdAtMeta = const VerificationMeta(
    'createdAt',
  );
  @override
  late final GeneratedColumn<DateTime> createdAt = GeneratedColumn<DateTime>(
    'created_at',
    aliasedName,
    false,
    type: DriftSqlType.dateTime,
    requiredDuringInsert: true,
  );
  @override
  List<GeneratedColumn> get $columns => [operationId, createdAt];
  @override
  String get aliasedName => _alias ?? actualTableName;
  @override
  String get actualTableName => $name;
  static const String $name = 'widget_operations';
  @override
  VerificationContext validateIntegrity(
    Insertable<WidgetOperation> instance, {
    bool isInserting = false,
  }) {
    final context = VerificationContext();
    final data = instance.toColumns(true);
    if (data.containsKey('operation_id')) {
      context.handle(
        _operationIdMeta,
        operationId.isAcceptableOrUnknown(
          data['operation_id']!,
          _operationIdMeta,
        ),
      );
    } else if (isInserting) {
      context.missing(_operationIdMeta);
    }
    if (data.containsKey('created_at')) {
      context.handle(
        _createdAtMeta,
        createdAt.isAcceptableOrUnknown(data['created_at']!, _createdAtMeta),
      );
    } else if (isInserting) {
      context.missing(_createdAtMeta);
    }
    return context;
  }

  @override
  Set<GeneratedColumn> get $primaryKey => {operationId};
  @override
  WidgetOperation map(Map<String, dynamic> data, {String? tablePrefix}) {
    final effectivePrefix = tablePrefix != null ? '$tablePrefix.' : '';
    return WidgetOperation(
      operationId: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}operation_id'],
      )!,
      createdAt: attachedDatabase.typeMapping.read(
        DriftSqlType.dateTime,
        data['${effectivePrefix}created_at'],
      )!,
    );
  }

  @override
  $WidgetOperationsTable createAlias(String alias) {
    return $WidgetOperationsTable(attachedDatabase, alias);
  }
}

class WidgetOperation extends DataClass implements Insertable<WidgetOperation> {
  final String operationId;
  final DateTime createdAt;
  const WidgetOperation({required this.operationId, required this.createdAt});
  @override
  Map<String, Expression> toColumns(bool nullToAbsent) {
    final map = <String, Expression>{};
    map['operation_id'] = Variable<String>(operationId);
    map['created_at'] = Variable<DateTime>(createdAt);
    return map;
  }

  WidgetOperationsCompanion toCompanion(bool nullToAbsent) {
    return WidgetOperationsCompanion(
      operationId: Value(operationId),
      createdAt: Value(createdAt),
    );
  }

  factory WidgetOperation.fromJson(
    Map<String, dynamic> json, {
    ValueSerializer? serializer,
  }) {
    serializer ??= driftRuntimeOptions.defaultSerializer;
    return WidgetOperation(
      operationId: serializer.fromJson<String>(json['operationId']),
      createdAt: serializer.fromJson<DateTime>(json['createdAt']),
    );
  }
  @override
  Map<String, dynamic> toJson({ValueSerializer? serializer}) {
    serializer ??= driftRuntimeOptions.defaultSerializer;
    return <String, dynamic>{
      'operationId': serializer.toJson<String>(operationId),
      'createdAt': serializer.toJson<DateTime>(createdAt),
    };
  }

  WidgetOperation copyWith({String? operationId, DateTime? createdAt}) =>
      WidgetOperation(
        operationId: operationId ?? this.operationId,
        createdAt: createdAt ?? this.createdAt,
      );
  WidgetOperation copyWithCompanion(WidgetOperationsCompanion data) {
    return WidgetOperation(
      operationId: data.operationId.present
          ? data.operationId.value
          : this.operationId,
      createdAt: data.createdAt.present ? data.createdAt.value : this.createdAt,
    );
  }

  @override
  String toString() {
    return (StringBuffer('WidgetOperation(')
          ..write('operationId: $operationId, ')
          ..write('createdAt: $createdAt')
          ..write(')'))
        .toString();
  }

  @override
  int get hashCode => Object.hash(operationId, createdAt);
  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      (other is WidgetOperation &&
          other.operationId == this.operationId &&
          other.createdAt == this.createdAt);
}

class WidgetOperationsCompanion extends UpdateCompanion<WidgetOperation> {
  final Value<String> operationId;
  final Value<DateTime> createdAt;
  final Value<int> rowid;
  const WidgetOperationsCompanion({
    this.operationId = const Value.absent(),
    this.createdAt = const Value.absent(),
    this.rowid = const Value.absent(),
  });
  WidgetOperationsCompanion.insert({
    required String operationId,
    required DateTime createdAt,
    this.rowid = const Value.absent(),
  }) : operationId = Value(operationId),
       createdAt = Value(createdAt);
  static Insertable<WidgetOperation> custom({
    Expression<String>? operationId,
    Expression<DateTime>? createdAt,
    Expression<int>? rowid,
  }) {
    return RawValuesInsertable({
      if (operationId != null) 'operation_id': operationId,
      if (createdAt != null) 'created_at': createdAt,
      if (rowid != null) 'rowid': rowid,
    });
  }

  WidgetOperationsCompanion copyWith({
    Value<String>? operationId,
    Value<DateTime>? createdAt,
    Value<int>? rowid,
  }) {
    return WidgetOperationsCompanion(
      operationId: operationId ?? this.operationId,
      createdAt: createdAt ?? this.createdAt,
      rowid: rowid ?? this.rowid,
    );
  }

  @override
  Map<String, Expression> toColumns(bool nullToAbsent) {
    final map = <String, Expression>{};
    if (operationId.present) {
      map['operation_id'] = Variable<String>(operationId.value);
    }
    if (createdAt.present) {
      map['created_at'] = Variable<DateTime>(createdAt.value);
    }
    if (rowid.present) {
      map['rowid'] = Variable<int>(rowid.value);
    }
    return map;
  }

  @override
  String toString() {
    return (StringBuffer('WidgetOperationsCompanion(')
          ..write('operationId: $operationId, ')
          ..write('createdAt: $createdAt, ')
          ..write('rowid: $rowid')
          ..write(')'))
        .toString();
  }
}

abstract class _$AppDatabase extends GeneratedDatabase {
  _$AppDatabase(QueryExecutor e) : super(e);
  $AppDatabaseManager get managers => $AppDatabaseManager(this);
  late final $CategoriesTable categories = $CategoriesTable(this);
  late final $HabitsTable habits = $HabitsTable(this);
  late final $ChecksTable checks = $ChecksTable(this);
  late final $PreferencesTable preferences = $PreferencesTable(this);
  late final $HabitNotesTable habitNotes = $HabitNotesTable(this);
  late final $WidgetOperationsTable widgetOperations = $WidgetOperationsTable(
    this,
  );
  @override
  Iterable<TableInfo<Table, Object?>> get allTables =>
      allSchemaEntities.whereType<TableInfo<Table, Object?>>();
  @override
  List<DatabaseSchemaEntity> get allSchemaEntities => [
    categories,
    habits,
    checks,
    preferences,
    habitNotes,
    widgetOperations,
  ];
}

typedef $$CategoriesTableCreateCompanionBuilder = CategoriesCompanion Function({
  Value<int> id,
  required String name,
  Value<int> sortOrder,
});
typedef $$CategoriesTableUpdateCompanionBuilder = CategoriesCompanion Function({
  Value<int> id,
  Value<String> name,
  Value<int> sortOrder,
});

final class $$CategoriesTableReferences
    extends BaseReferences<_$AppDatabase, $CategoriesTable, Category> {
  $$CategoriesTableReferences(super.$_db, super.$_table, super.$_typedResult);

  static MultiTypedResultKey<$HabitsTable, List<Habit>> _habitsRefsTable(
    _$AppDatabase db,
  ) => MultiTypedResultKey.fromTable(
    db.habits,
    aliasName: 'categories__id__habits__category_id',
  );

  $$HabitsTableProcessedTableManager get habitsRefs {
    final manager = $$HabitsTableTableManager(
      $_db,
      $_db.habits,
    ).filter((f) => f.categoryId.id.sqlEquals($_itemColumn<int>('id')!));

    final cache = $_typedResult.readTableOrNull(_habitsRefsTable($_db));
    return ProcessedTableManager(
      manager.$state.copyWith(prefetchedData: cache),
    );
  }
}

class $$CategoriesTableFilterComposer
    extends Composer<_$AppDatabase, $CategoriesTable> {
  $$CategoriesTableFilterComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  ColumnFilters<int> get id => $composableBuilder(
    column: $table.id,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get name => $composableBuilder(
    column: $table.name,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<int> get sortOrder => $composableBuilder(
    column: $table.sortOrder,
    builder: (column) => ColumnFilters(column),
  );

  Expression<bool> habitsRefs(
    Expression<bool> Function($$HabitsTableFilterComposer f) f,
  ) {
    final $$HabitsTableFilterComposer composer = $composerBuilder(
      composer: this,
      getCurrentColumn: (t) => t.id,
      referencedTable: $db.habits,
      getReferencedColumn: (t) => t.categoryId,
      builder:
          (
            joinBuilder, {
            $addJoinBuilderToRootComposer,
            $removeJoinBuilderFromRootComposer,
          }) => $$HabitsTableFilterComposer(
            $db: $db,
            $table: $db.habits,
            $addJoinBuilderToRootComposer: $addJoinBuilderToRootComposer,
            joinBuilder: joinBuilder,
            $removeJoinBuilderFromRootComposer:
                $removeJoinBuilderFromRootComposer,
          ),
    );
    return f(composer);
  }
}

class $$CategoriesTableOrderingComposer
    extends Composer<_$AppDatabase, $CategoriesTable> {
  $$CategoriesTableOrderingComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  ColumnOrderings<int> get id => $composableBuilder(
    column: $table.id,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get name => $composableBuilder(
    column: $table.name,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<int> get sortOrder => $composableBuilder(
    column: $table.sortOrder,
    builder: (column) => ColumnOrderings(column),
  );
}

class $$CategoriesTableAnnotationComposer
    extends Composer<_$AppDatabase, $CategoriesTable> {
  $$CategoriesTableAnnotationComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  GeneratedColumn<int> get id =>
      $composableBuilder(column: $table.id, builder: (column) => column);

  GeneratedColumn<String> get name =>
      $composableBuilder(column: $table.name, builder: (column) => column);

  GeneratedColumn<int> get sortOrder =>
      $composableBuilder(column: $table.sortOrder, builder: (column) => column);

  Expression<T> habitsRefs<T extends Object>(
    Expression<T> Function($$HabitsTableAnnotationComposer a) f,
  ) {
    final $$HabitsTableAnnotationComposer composer = $composerBuilder(
      composer: this,
      getCurrentColumn: (t) => t.id,
      referencedTable: $db.habits,
      getReferencedColumn: (t) => t.categoryId,
      builder:
          (
            joinBuilder, {
            $addJoinBuilderToRootComposer,
            $removeJoinBuilderFromRootComposer,
          }) => $$HabitsTableAnnotationComposer(
            $db: $db,
            $table: $db.habits,
            $addJoinBuilderToRootComposer: $addJoinBuilderToRootComposer,
            joinBuilder: joinBuilder,
            $removeJoinBuilderFromRootComposer:
                $removeJoinBuilderFromRootComposer,
          ),
    );
    return f(composer);
  }
}

class $$CategoriesTableTableManager
    extends
        RootTableManager<
          _$AppDatabase,
          $CategoriesTable,
          Category,
          $$CategoriesTableFilterComposer,
          $$CategoriesTableOrderingComposer,
          $$CategoriesTableAnnotationComposer,
          $$CategoriesTableCreateCompanionBuilder,
          $$CategoriesTableUpdateCompanionBuilder,
          (Category, $$CategoriesTableReferences),
          Category,
          PrefetchHooks Function({bool habitsRefs})
        > {
  $$CategoriesTableTableManager(_$AppDatabase db, $CategoriesTable table)
    : super(
        TableManagerState(
          db: db,
          table: table,
          createFilteringComposer: () =>
              $$CategoriesTableFilterComposer($db: db, $table: table),
          createOrderingComposer: () =>
              $$CategoriesTableOrderingComposer($db: db, $table: table),
          createComputedFieldComposer: () =>
              $$CategoriesTableAnnotationComposer($db: db, $table: table),
          updateCompanionCallback: ({
            Value<int> id = const Value.absent(),
            Value<String> name = const Value.absent(),
            Value<int> sortOrder = const Value.absent(),
          }) => CategoriesCompanion(id: id, name: name, sortOrder: sortOrder),
          createCompanionCallback:
              ({
                Value<int> id = const Value.absent(),
                required String name,
                Value<int> sortOrder = const Value.absent(),
              }) => CategoriesCompanion.insert(
                id: id,
                name: name,
                sortOrder: sortOrder,
              ),
          withReferenceMapper: (p0) => p0
              .map(
                (e) => (
                  e.readTable<$CategoriesTable, Category>(table),
                  $$CategoriesTableReferences(db, table, e),
                ),
              )
              .toList(),
          prefetchHooksCallback: ({habitsRefs = false}) {
            return PrefetchHooks(
              db: db,
              explicitlyWatchedTables: [if (habitsRefs) db.habits],
              addJoins: null,
              getPrefetchedDataCallback: (items) async {
                return [
                  if (habitsRefs)
                    await $_getPrefetchedDataByColumns<
                      Category,
                      $CategoriesTable,
                      Habit,
                      $HabitsTable
                    >(
                      currentTable: table,
                      referencedTable: $$CategoriesTableReferences
                          ._habitsRefsTable(db),
                      managerFromTypedResult: (p0) =>
                          $$CategoriesTableReferences(db, table, p0).habitsRefs,
                      currentColumn: 'id',
                      referencedColumn: 'category_id',
                      typedResults: items,
                    ),
                ];
              },
            );
          },
        ),
      );
}

typedef $$CategoriesTableProcessedTableManager =
    ProcessedTableManager<
      _$AppDatabase,
      $CategoriesTable,
      Category,
      $$CategoriesTableFilterComposer,
      $$CategoriesTableOrderingComposer,
      $$CategoriesTableAnnotationComposer,
      $$CategoriesTableCreateCompanionBuilder,
      $$CategoriesTableUpdateCompanionBuilder,
      (Category, $$CategoriesTableReferences),
      Category,
      PrefetchHooks Function({bool habitsRefs})
    >;
typedef $$HabitsTableCreateCompanionBuilder = HabitsCompanion Function({
  Value<int> id,
  required String name,
  Value<String?> description,
  Value<String> emoji,
  Value<int> color,
  Value<int> dailyTarget,
  Value<String> periodKind,
  Value<int> periodTarget,
  Value<int?> categoryId,
  Value<String> startDay,
  Value<String?> endDay,
  Value<bool> archived,
  required DateTime createdAt,
  Value<String?> habitUuid,
});
typedef $$HabitsTableUpdateCompanionBuilder = HabitsCompanion Function({
  Value<int> id,
  Value<String> name,
  Value<String?> description,
  Value<String> emoji,
  Value<int> color,
  Value<int> dailyTarget,
  Value<String> periodKind,
  Value<int> periodTarget,
  Value<int?> categoryId,
  Value<String> startDay,
  Value<String?> endDay,
  Value<bool> archived,
  Value<DateTime> createdAt,
  Value<String?> habitUuid,
});

final class $$HabitsTableReferences
    extends BaseReferences<_$AppDatabase, $HabitsTable, Habit> {
  $$HabitsTableReferences(super.$_db, super.$_table, super.$_typedResult);

  static $CategoriesTable _categoryIdTable(_$AppDatabase db) =>
      db.categories.createAlias('habits__category_id__categories__id');

  $$CategoriesTableProcessedTableManager? get categoryId {
    final $_column = $_itemColumn<int>('category_id');
    if ($_column == null) return null;
    final manager = $$CategoriesTableTableManager(
      $_db,
      $_db.categories,
    ).filter((f) => f.id.sqlEquals($_column));
    final item = $_typedResult.readTableOrNull(_categoryIdTable($_db));
    if (item == null) return manager;
    return ProcessedTableManager(
      manager.$state.copyWith(prefetchedData: [item]),
    );
  }

  static MultiTypedResultKey<$ChecksTable, List<Check>> _checksRefsTable(
    _$AppDatabase db,
  ) => MultiTypedResultKey.fromTable(
    db.checks,
    aliasName: 'habits__id__checks__habit_id',
  );

  $$ChecksTableProcessedTableManager get checksRefs {
    final manager = $$ChecksTableTableManager(
      $_db,
      $_db.checks,
    ).filter((f) => f.habitId.id.sqlEquals($_itemColumn<int>('id')!));

    final cache = $_typedResult.readTableOrNull(_checksRefsTable($_db));
    return ProcessedTableManager(
      manager.$state.copyWith(prefetchedData: cache),
    );
  }
}

class $$HabitsTableFilterComposer
    extends Composer<_$AppDatabase, $HabitsTable> {
  $$HabitsTableFilterComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  ColumnFilters<int> get id => $composableBuilder(
    column: $table.id,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get name => $composableBuilder(
    column: $table.name,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get description => $composableBuilder(
    column: $table.description,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get emoji => $composableBuilder(
    column: $table.emoji,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<int> get color => $composableBuilder(
    column: $table.color,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<int> get dailyTarget => $composableBuilder(
    column: $table.dailyTarget,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get periodKind => $composableBuilder(
    column: $table.periodKind,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<int> get periodTarget => $composableBuilder(
    column: $table.periodTarget,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get startDay => $composableBuilder(
    column: $table.startDay,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get endDay => $composableBuilder(
    column: $table.endDay,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<bool> get archived => $composableBuilder(
    column: $table.archived,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<DateTime> get createdAt => $composableBuilder(
    column: $table.createdAt,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get habitUuid => $composableBuilder(
    column: $table.habitUuid,
    builder: (column) => ColumnFilters(column),
  );

  $$CategoriesTableFilterComposer get categoryId {
    final $$CategoriesTableFilterComposer composer = $composerBuilder(
      composer: this,
      getCurrentColumn: (t) => t.categoryId,
      referencedTable: $db.categories,
      getReferencedColumn: (t) => t.id,
      builder:
          (
            joinBuilder, {
            $addJoinBuilderToRootComposer,
            $removeJoinBuilderFromRootComposer,
          }) => $$CategoriesTableFilterComposer(
            $db: $db,
            $table: $db.categories,
            $addJoinBuilderToRootComposer: $addJoinBuilderToRootComposer,
            joinBuilder: joinBuilder,
            $removeJoinBuilderFromRootComposer:
                $removeJoinBuilderFromRootComposer,
          ),
    );
    return composer;
  }

  Expression<bool> checksRefs(
    Expression<bool> Function($$ChecksTableFilterComposer f) f,
  ) {
    final $$ChecksTableFilterComposer composer = $composerBuilder(
      composer: this,
      getCurrentColumn: (t) => t.id,
      referencedTable: $db.checks,
      getReferencedColumn: (t) => t.habitId,
      builder:
          (
            joinBuilder, {
            $addJoinBuilderToRootComposer,
            $removeJoinBuilderFromRootComposer,
          }) => $$ChecksTableFilterComposer(
            $db: $db,
            $table: $db.checks,
            $addJoinBuilderToRootComposer: $addJoinBuilderToRootComposer,
            joinBuilder: joinBuilder,
            $removeJoinBuilderFromRootComposer:
                $removeJoinBuilderFromRootComposer,
          ),
    );
    return f(composer);
  }
}

class $$HabitsTableOrderingComposer
    extends Composer<_$AppDatabase, $HabitsTable> {
  $$HabitsTableOrderingComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  ColumnOrderings<int> get id => $composableBuilder(
    column: $table.id,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get name => $composableBuilder(
    column: $table.name,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get description => $composableBuilder(
    column: $table.description,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get emoji => $composableBuilder(
    column: $table.emoji,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<int> get color => $composableBuilder(
    column: $table.color,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<int> get dailyTarget => $composableBuilder(
    column: $table.dailyTarget,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get periodKind => $composableBuilder(
    column: $table.periodKind,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<int> get periodTarget => $composableBuilder(
    column: $table.periodTarget,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get startDay => $composableBuilder(
    column: $table.startDay,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get endDay => $composableBuilder(
    column: $table.endDay,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<bool> get archived => $composableBuilder(
    column: $table.archived,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<DateTime> get createdAt => $composableBuilder(
    column: $table.createdAt,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get habitUuid => $composableBuilder(
    column: $table.habitUuid,
    builder: (column) => ColumnOrderings(column),
  );

  $$CategoriesTableOrderingComposer get categoryId {
    final $$CategoriesTableOrderingComposer composer = $composerBuilder(
      composer: this,
      getCurrentColumn: (t) => t.categoryId,
      referencedTable: $db.categories,
      getReferencedColumn: (t) => t.id,
      builder:
          (
            joinBuilder, {
            $addJoinBuilderToRootComposer,
            $removeJoinBuilderFromRootComposer,
          }) => $$CategoriesTableOrderingComposer(
            $db: $db,
            $table: $db.categories,
            $addJoinBuilderToRootComposer: $addJoinBuilderToRootComposer,
            joinBuilder: joinBuilder,
            $removeJoinBuilderFromRootComposer:
                $removeJoinBuilderFromRootComposer,
          ),
    );
    return composer;
  }
}

class $$HabitsTableAnnotationComposer
    extends Composer<_$AppDatabase, $HabitsTable> {
  $$HabitsTableAnnotationComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  GeneratedColumn<int> get id =>
      $composableBuilder(column: $table.id, builder: (column) => column);

  GeneratedColumn<String> get name =>
      $composableBuilder(column: $table.name, builder: (column) => column);

  GeneratedColumn<String> get description => $composableBuilder(
    column: $table.description,
    builder: (column) => column,
  );

  GeneratedColumn<String> get emoji =>
      $composableBuilder(column: $table.emoji, builder: (column) => column);

  GeneratedColumn<int> get color =>
      $composableBuilder(column: $table.color, builder: (column) => column);

  GeneratedColumn<int> get dailyTarget => $composableBuilder(
    column: $table.dailyTarget,
    builder: (column) => column,
  );

  GeneratedColumn<String> get periodKind => $composableBuilder(
    column: $table.periodKind,
    builder: (column) => column,
  );

  GeneratedColumn<int> get periodTarget => $composableBuilder(
    column: $table.periodTarget,
    builder: (column) => column,
  );

  GeneratedColumn<String> get startDay =>
      $composableBuilder(column: $table.startDay, builder: (column) => column);

  GeneratedColumn<String> get endDay =>
      $composableBuilder(column: $table.endDay, builder: (column) => column);

  GeneratedColumn<bool> get archived =>
      $composableBuilder(column: $table.archived, builder: (column) => column);

  GeneratedColumn<DateTime> get createdAt =>
      $composableBuilder(column: $table.createdAt, builder: (column) => column);

  GeneratedColumn<String> get habitUuid =>
      $composableBuilder(column: $table.habitUuid, builder: (column) => column);

  $$CategoriesTableAnnotationComposer get categoryId {
    final $$CategoriesTableAnnotationComposer composer = $composerBuilder(
      composer: this,
      getCurrentColumn: (t) => t.categoryId,
      referencedTable: $db.categories,
      getReferencedColumn: (t) => t.id,
      builder:
          (
            joinBuilder, {
            $addJoinBuilderToRootComposer,
            $removeJoinBuilderFromRootComposer,
          }) => $$CategoriesTableAnnotationComposer(
            $db: $db,
            $table: $db.categories,
            $addJoinBuilderToRootComposer: $addJoinBuilderToRootComposer,
            joinBuilder: joinBuilder,
            $removeJoinBuilderFromRootComposer:
                $removeJoinBuilderFromRootComposer,
          ),
    );
    return composer;
  }

  Expression<T> checksRefs<T extends Object>(
    Expression<T> Function($$ChecksTableAnnotationComposer a) f,
  ) {
    final $$ChecksTableAnnotationComposer composer = $composerBuilder(
      composer: this,
      getCurrentColumn: (t) => t.id,
      referencedTable: $db.checks,
      getReferencedColumn: (t) => t.habitId,
      builder:
          (
            joinBuilder, {
            $addJoinBuilderToRootComposer,
            $removeJoinBuilderFromRootComposer,
          }) => $$ChecksTableAnnotationComposer(
            $db: $db,
            $table: $db.checks,
            $addJoinBuilderToRootComposer: $addJoinBuilderToRootComposer,
            joinBuilder: joinBuilder,
            $removeJoinBuilderFromRootComposer:
                $removeJoinBuilderFromRootComposer,
          ),
    );
    return f(composer);
  }
}

class $$HabitsTableTableManager
    extends
        RootTableManager<
          _$AppDatabase,
          $HabitsTable,
          Habit,
          $$HabitsTableFilterComposer,
          $$HabitsTableOrderingComposer,
          $$HabitsTableAnnotationComposer,
          $$HabitsTableCreateCompanionBuilder,
          $$HabitsTableUpdateCompanionBuilder,
          (Habit, $$HabitsTableReferences),
          Habit,
          PrefetchHooks Function({bool categoryId, bool checksRefs})
        > {
  $$HabitsTableTableManager(_$AppDatabase db, $HabitsTable table)
    : super(
        TableManagerState(
          db: db,
          table: table,
          createFilteringComposer: () =>
              $$HabitsTableFilterComposer($db: db, $table: table),
          createOrderingComposer: () =>
              $$HabitsTableOrderingComposer($db: db, $table: table),
          createComputedFieldComposer: () =>
              $$HabitsTableAnnotationComposer($db: db, $table: table),
          updateCompanionCallback:
              ({
                Value<int> id = const Value.absent(),
                Value<String> name = const Value.absent(),
                Value<String?> description = const Value.absent(),
                Value<String> emoji = const Value.absent(),
                Value<int> color = const Value.absent(),
                Value<int> dailyTarget = const Value.absent(),
                Value<String> periodKind = const Value.absent(),
                Value<int> periodTarget = const Value.absent(),
                Value<int?> categoryId = const Value.absent(),
                Value<String> startDay = const Value.absent(),
                Value<String?> endDay = const Value.absent(),
                Value<bool> archived = const Value.absent(),
                Value<DateTime> createdAt = const Value.absent(),
                Value<String?> habitUuid = const Value.absent(),
              }) => HabitsCompanion(
                id: id,
                name: name,
                description: description,
                emoji: emoji,
                color: color,
                dailyTarget: dailyTarget,
                periodKind: periodKind,
                periodTarget: periodTarget,
                categoryId: categoryId,
                startDay: startDay,
                endDay: endDay,
                archived: archived,
                createdAt: createdAt,
                habitUuid: habitUuid,
              ),
          createCompanionCallback:
              ({
                Value<int> id = const Value.absent(),
                required String name,
                Value<String?> description = const Value.absent(),
                Value<String> emoji = const Value.absent(),
                Value<int> color = const Value.absent(),
                Value<int> dailyTarget = const Value.absent(),
                Value<String> periodKind = const Value.absent(),
                Value<int> periodTarget = const Value.absent(),
                Value<int?> categoryId = const Value.absent(),
                Value<String> startDay = const Value.absent(),
                Value<String?> endDay = const Value.absent(),
                Value<bool> archived = const Value.absent(),
                required DateTime createdAt,
                Value<String?> habitUuid = const Value.absent(),
              }) => HabitsCompanion.insert(
                id: id,
                name: name,
                description: description,
                emoji: emoji,
                color: color,
                dailyTarget: dailyTarget,
                periodKind: periodKind,
                periodTarget: periodTarget,
                categoryId: categoryId,
                startDay: startDay,
                endDay: endDay,
                archived: archived,
                createdAt: createdAt,
                habitUuid: habitUuid,
              ),
          withReferenceMapper: (p0) => p0
              .map(
                (e) => (
                  e.readTable<$HabitsTable, Habit>(table),
                  $$HabitsTableReferences(db, table, e),
                ),
              )
              .toList(),
          prefetchHooksCallback: ({categoryId = false, checksRefs = false}) {
            return PrefetchHooks(
              db: db,
              explicitlyWatchedTables: [if (checksRefs) db.checks],
              addJoins:
                  <
                    T extends TableManagerState<
                      dynamic,
                      dynamic,
                      dynamic,
                      dynamic,
                      dynamic,
                      dynamic,
                      dynamic,
                      dynamic,
                      dynamic,
                      dynamic,
                      dynamic
                    >
                  >(state) {
                    if (categoryId) {
                      state = state.withJoin(
                        currentTable: table,
                        currentColumn: table.categoryId,
                        referencedTable: $$HabitsTableReferences
                            ._categoryIdTable(db),
                        referencedColumn: $$HabitsTableReferences
                            ._categoryIdTable(db)
                            .id,
                      ) as T;
                    }

                    return state;
                  },
              getPrefetchedDataCallback: (items) async {
                return [
                  if (checksRefs)
                    await $_getPrefetchedDataByColumns<
                      Habit,
                      $HabitsTable,
                      Check,
                      $ChecksTable
                    >(
                      currentTable: table,
                      referencedTable: $$HabitsTableReferences._checksRefsTable(
                        db,
                      ),
                      managerFromTypedResult: (p0) =>
                          $$HabitsTableReferences(db, table, p0).checksRefs,
                      currentColumn: 'id',
                      referencedColumn: 'habit_id',
                      typedResults: items,
                    ),
                ];
              },
            );
          },
        ),
      );
}

typedef $$HabitsTableProcessedTableManager =
    ProcessedTableManager<
      _$AppDatabase,
      $HabitsTable,
      Habit,
      $$HabitsTableFilterComposer,
      $$HabitsTableOrderingComposer,
      $$HabitsTableAnnotationComposer,
      $$HabitsTableCreateCompanionBuilder,
      $$HabitsTableUpdateCompanionBuilder,
      (Habit, $$HabitsTableReferences),
      Habit,
      PrefetchHooks Function({bool categoryId, bool checksRefs})
    >;
typedef $$ChecksTableCreateCompanionBuilder = ChecksCompanion Function({
  Value<int> id,
  required int habitId,
  required String dayKey,
  required int count,
});
typedef $$ChecksTableUpdateCompanionBuilder = ChecksCompanion Function({
  Value<int> id,
  Value<int> habitId,
  Value<String> dayKey,
  Value<int> count,
});

final class $$ChecksTableReferences
    extends BaseReferences<_$AppDatabase, $ChecksTable, Check> {
  $$ChecksTableReferences(super.$_db, super.$_table, super.$_typedResult);

  static $HabitsTable _habitIdTable(_$AppDatabase db) =>
      db.habits.createAlias('checks__habit_id__habits__id');

  $$HabitsTableProcessedTableManager get habitId {
    final $_column = $_itemColumn<int>('habit_id')!;

    final manager = $$HabitsTableTableManager(
      $_db,
      $_db.habits,
    ).filter((f) => f.id.sqlEquals($_column));
    final item = $_typedResult.readTableOrNull(_habitIdTable($_db));
    if (item == null) return manager;
    return ProcessedTableManager(
      manager.$state.copyWith(prefetchedData: [item]),
    );
  }
}

class $$ChecksTableFilterComposer
    extends Composer<_$AppDatabase, $ChecksTable> {
  $$ChecksTableFilterComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  ColumnFilters<int> get id => $composableBuilder(
    column: $table.id,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get dayKey => $composableBuilder(
    column: $table.dayKey,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<int> get count => $composableBuilder(
    column: $table.count,
    builder: (column) => ColumnFilters(column),
  );

  $$HabitsTableFilterComposer get habitId {
    final $$HabitsTableFilterComposer composer = $composerBuilder(
      composer: this,
      getCurrentColumn: (t) => t.habitId,
      referencedTable: $db.habits,
      getReferencedColumn: (t) => t.id,
      builder:
          (
            joinBuilder, {
            $addJoinBuilderToRootComposer,
            $removeJoinBuilderFromRootComposer,
          }) => $$HabitsTableFilterComposer(
            $db: $db,
            $table: $db.habits,
            $addJoinBuilderToRootComposer: $addJoinBuilderToRootComposer,
            joinBuilder: joinBuilder,
            $removeJoinBuilderFromRootComposer:
                $removeJoinBuilderFromRootComposer,
          ),
    );
    return composer;
  }
}

class $$ChecksTableOrderingComposer
    extends Composer<_$AppDatabase, $ChecksTable> {
  $$ChecksTableOrderingComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  ColumnOrderings<int> get id => $composableBuilder(
    column: $table.id,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get dayKey => $composableBuilder(
    column: $table.dayKey,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<int> get count => $composableBuilder(
    column: $table.count,
    builder: (column) => ColumnOrderings(column),
  );

  $$HabitsTableOrderingComposer get habitId {
    final $$HabitsTableOrderingComposer composer = $composerBuilder(
      composer: this,
      getCurrentColumn: (t) => t.habitId,
      referencedTable: $db.habits,
      getReferencedColumn: (t) => t.id,
      builder:
          (
            joinBuilder, {
            $addJoinBuilderToRootComposer,
            $removeJoinBuilderFromRootComposer,
          }) => $$HabitsTableOrderingComposer(
            $db: $db,
            $table: $db.habits,
            $addJoinBuilderToRootComposer: $addJoinBuilderToRootComposer,
            joinBuilder: joinBuilder,
            $removeJoinBuilderFromRootComposer:
                $removeJoinBuilderFromRootComposer,
          ),
    );
    return composer;
  }
}

class $$ChecksTableAnnotationComposer
    extends Composer<_$AppDatabase, $ChecksTable> {
  $$ChecksTableAnnotationComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  GeneratedColumn<int> get id =>
      $composableBuilder(column: $table.id, builder: (column) => column);

  GeneratedColumn<String> get dayKey =>
      $composableBuilder(column: $table.dayKey, builder: (column) => column);

  GeneratedColumn<int> get count =>
      $composableBuilder(column: $table.count, builder: (column) => column);

  $$HabitsTableAnnotationComposer get habitId {
    final $$HabitsTableAnnotationComposer composer = $composerBuilder(
      composer: this,
      getCurrentColumn: (t) => t.habitId,
      referencedTable: $db.habits,
      getReferencedColumn: (t) => t.id,
      builder:
          (
            joinBuilder, {
            $addJoinBuilderToRootComposer,
            $removeJoinBuilderFromRootComposer,
          }) => $$HabitsTableAnnotationComposer(
            $db: $db,
            $table: $db.habits,
            $addJoinBuilderToRootComposer: $addJoinBuilderToRootComposer,
            joinBuilder: joinBuilder,
            $removeJoinBuilderFromRootComposer:
                $removeJoinBuilderFromRootComposer,
          ),
    );
    return composer;
  }
}

class $$ChecksTableTableManager
    extends
        RootTableManager<
          _$AppDatabase,
          $ChecksTable,
          Check,
          $$ChecksTableFilterComposer,
          $$ChecksTableOrderingComposer,
          $$ChecksTableAnnotationComposer,
          $$ChecksTableCreateCompanionBuilder,
          $$ChecksTableUpdateCompanionBuilder,
          (Check, $$ChecksTableReferences),
          Check,
          PrefetchHooks Function({bool habitId})
        > {
  $$ChecksTableTableManager(_$AppDatabase db, $ChecksTable table)
    : super(
        TableManagerState(
          db: db,
          table: table,
          createFilteringComposer: () =>
              $$ChecksTableFilterComposer($db: db, $table: table),
          createOrderingComposer: () =>
              $$ChecksTableOrderingComposer($db: db, $table: table),
          createComputedFieldComposer: () =>
              $$ChecksTableAnnotationComposer($db: db, $table: table),
          updateCompanionCallback:
              ({
                Value<int> id = const Value.absent(),
                Value<int> habitId = const Value.absent(),
                Value<String> dayKey = const Value.absent(),
                Value<int> count = const Value.absent(),
              }) => ChecksCompanion(
                id: id,
                habitId: habitId,
                dayKey: dayKey,
                count: count,
              ),
          createCompanionCallback:
              ({
                Value<int> id = const Value.absent(),
                required int habitId,
                required String dayKey,
                required int count,
              }) => ChecksCompanion.insert(
                id: id,
                habitId: habitId,
                dayKey: dayKey,
                count: count,
              ),
          withReferenceMapper: (p0) => p0
              .map(
                (e) => (
                  e.readTable<$ChecksTable, Check>(table),
                  $$ChecksTableReferences(db, table, e),
                ),
              )
              .toList(),
          prefetchHooksCallback: ({habitId = false}) {
            return PrefetchHooks(
              db: db,
              explicitlyWatchedTables: [],
              addJoins:
                  <
                    T extends TableManagerState<
                      dynamic,
                      dynamic,
                      dynamic,
                      dynamic,
                      dynamic,
                      dynamic,
                      dynamic,
                      dynamic,
                      dynamic,
                      dynamic,
                      dynamic
                    >
                  >(state) {
                    if (habitId) {
                      state = state.withJoin(
                        currentTable: table,
                        currentColumn: table.habitId,
                        referencedTable: $$ChecksTableReferences._habitIdTable(
                          db,
                        ),
                        referencedColumn: $$ChecksTableReferences
                            ._habitIdTable(db)
                            .id,
                      ) as T;
                    }

                    return state;
                  },
              getPrefetchedDataCallback: (items) async {
                return [];
              },
            );
          },
        ),
      );
}

typedef $$ChecksTableProcessedTableManager =
    ProcessedTableManager<
      _$AppDatabase,
      $ChecksTable,
      Check,
      $$ChecksTableFilterComposer,
      $$ChecksTableOrderingComposer,
      $$ChecksTableAnnotationComposer,
      $$ChecksTableCreateCompanionBuilder,
      $$ChecksTableUpdateCompanionBuilder,
      (Check, $$ChecksTableReferences),
      Check,
      PrefetchHooks Function({bool habitId})
    >;
typedef $$PreferencesTableCreateCompanionBuilder =
    PreferencesCompanion Function({
      Value<int> id,
      required int weekStart,
      Value<String> cardOrder,
      Value<bool> showCheckNumbers,
      Value<String> uiPrefs,
      Value<String> homeHabitOrder,
      Value<String> homeStorageOrder,
    });
typedef $$PreferencesTableUpdateCompanionBuilder =
    PreferencesCompanion Function({
      Value<int> id,
      Value<int> weekStart,
      Value<String> cardOrder,
      Value<bool> showCheckNumbers,
      Value<String> uiPrefs,
      Value<String> homeHabitOrder,
      Value<String> homeStorageOrder,
    });

class $$PreferencesTableFilterComposer
    extends Composer<_$AppDatabase, $PreferencesTable> {
  $$PreferencesTableFilterComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  ColumnFilters<int> get id => $composableBuilder(
    column: $table.id,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<int> get weekStart => $composableBuilder(
    column: $table.weekStart,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get cardOrder => $composableBuilder(
    column: $table.cardOrder,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<bool> get showCheckNumbers => $composableBuilder(
    column: $table.showCheckNumbers,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get uiPrefs => $composableBuilder(
    column: $table.uiPrefs,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get homeHabitOrder => $composableBuilder(
    column: $table.homeHabitOrder,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get homeStorageOrder => $composableBuilder(
    column: $table.homeStorageOrder,
    builder: (column) => ColumnFilters(column),
  );
}

class $$PreferencesTableOrderingComposer
    extends Composer<_$AppDatabase, $PreferencesTable> {
  $$PreferencesTableOrderingComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  ColumnOrderings<int> get id => $composableBuilder(
    column: $table.id,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<int> get weekStart => $composableBuilder(
    column: $table.weekStart,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get cardOrder => $composableBuilder(
    column: $table.cardOrder,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<bool> get showCheckNumbers => $composableBuilder(
    column: $table.showCheckNumbers,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get uiPrefs => $composableBuilder(
    column: $table.uiPrefs,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get homeHabitOrder => $composableBuilder(
    column: $table.homeHabitOrder,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get homeStorageOrder => $composableBuilder(
    column: $table.homeStorageOrder,
    builder: (column) => ColumnOrderings(column),
  );
}

class $$PreferencesTableAnnotationComposer
    extends Composer<_$AppDatabase, $PreferencesTable> {
  $$PreferencesTableAnnotationComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  GeneratedColumn<int> get id =>
      $composableBuilder(column: $table.id, builder: (column) => column);

  GeneratedColumn<int> get weekStart =>
      $composableBuilder(column: $table.weekStart, builder: (column) => column);

  GeneratedColumn<String> get cardOrder =>
      $composableBuilder(column: $table.cardOrder, builder: (column) => column);

  GeneratedColumn<bool> get showCheckNumbers => $composableBuilder(
    column: $table.showCheckNumbers,
    builder: (column) => column,
  );

  GeneratedColumn<String> get uiPrefs =>
      $composableBuilder(column: $table.uiPrefs, builder: (column) => column);

  GeneratedColumn<String> get homeHabitOrder => $composableBuilder(
    column: $table.homeHabitOrder,
    builder: (column) => column,
  );

  GeneratedColumn<String> get homeStorageOrder => $composableBuilder(
    column: $table.homeStorageOrder,
    builder: (column) => column,
  );
}

class $$PreferencesTableTableManager
    extends
        RootTableManager<
          _$AppDatabase,
          $PreferencesTable,
          Preference,
          $$PreferencesTableFilterComposer,
          $$PreferencesTableOrderingComposer,
          $$PreferencesTableAnnotationComposer,
          $$PreferencesTableCreateCompanionBuilder,
          $$PreferencesTableUpdateCompanionBuilder,
          (
            Preference,
            BaseReferences<_$AppDatabase, $PreferencesTable, Preference>,
          ),
          Preference,
          PrefetchHooks Function()
        > {
  $$PreferencesTableTableManager(_$AppDatabase db, $PreferencesTable table)
    : super(
        TableManagerState(
          db: db,
          table: table,
          createFilteringComposer: () =>
              $$PreferencesTableFilterComposer($db: db, $table: table),
          createOrderingComposer: () =>
              $$PreferencesTableOrderingComposer($db: db, $table: table),
          createComputedFieldComposer: () =>
              $$PreferencesTableAnnotationComposer($db: db, $table: table),
          updateCompanionCallback:
              ({
                Value<int> id = const Value.absent(),
                Value<int> weekStart = const Value.absent(),
                Value<String> cardOrder = const Value.absent(),
                Value<bool> showCheckNumbers = const Value.absent(),
                Value<String> uiPrefs = const Value.absent(),
                Value<String> homeHabitOrder = const Value.absent(),
                Value<String> homeStorageOrder = const Value.absent(),
              }) => PreferencesCompanion(
                id: id,
                weekStart: weekStart,
                cardOrder: cardOrder,
                showCheckNumbers: showCheckNumbers,
                uiPrefs: uiPrefs,
                homeHabitOrder: homeHabitOrder,
                homeStorageOrder: homeStorageOrder,
              ),
          createCompanionCallback:
              ({
                Value<int> id = const Value.absent(),
                required int weekStart,
                Value<String> cardOrder = const Value.absent(),
                Value<bool> showCheckNumbers = const Value.absent(),
                Value<String> uiPrefs = const Value.absent(),
                Value<String> homeHabitOrder = const Value.absent(),
                Value<String> homeStorageOrder = const Value.absent(),
              }) => PreferencesCompanion.insert(
                id: id,
                weekStart: weekStart,
                cardOrder: cardOrder,
                showCheckNumbers: showCheckNumbers,
                uiPrefs: uiPrefs,
                homeHabitOrder: homeHabitOrder,
                homeStorageOrder: homeStorageOrder,
              ),
          withReferenceMapper: (p0) => p0
              .map(
                (e) => (
                  e.readTable<$PreferencesTable, Preference>(table),
                  BaseReferences<_$AppDatabase, $PreferencesTable, Preference>(
                    db,
                    table,
                    e,
                  ),
                ),
              )
              .toList(),
          prefetchHooksCallback: null,
        ),
      );
}

typedef $$PreferencesTableProcessedTableManager =
    ProcessedTableManager<
      _$AppDatabase,
      $PreferencesTable,
      Preference,
      $$PreferencesTableFilterComposer,
      $$PreferencesTableOrderingComposer,
      $$PreferencesTableAnnotationComposer,
      $$PreferencesTableCreateCompanionBuilder,
      $$PreferencesTableUpdateCompanionBuilder,
      (
        Preference,
        BaseReferences<_$AppDatabase, $PreferencesTable, Preference>,
      ),
      Preference,
      PrefetchHooks Function()
    >;
typedef $$HabitNotesTableCreateCompanionBuilder = HabitNotesCompanion Function({
  Value<int> id,
  required int habitId,
  required String dayKey,
  required String body,
});
typedef $$HabitNotesTableUpdateCompanionBuilder = HabitNotesCompanion Function({
  Value<int> id,
  Value<int> habitId,
  Value<String> dayKey,
  Value<String> body,
});

class $$HabitNotesTableFilterComposer
    extends Composer<_$AppDatabase, $HabitNotesTable> {
  $$HabitNotesTableFilterComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  ColumnFilters<int> get id => $composableBuilder(
    column: $table.id,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<int> get habitId => $composableBuilder(
    column: $table.habitId,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get dayKey => $composableBuilder(
    column: $table.dayKey,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get body => $composableBuilder(
    column: $table.body,
    builder: (column) => ColumnFilters(column),
  );
}

class $$HabitNotesTableOrderingComposer
    extends Composer<_$AppDatabase, $HabitNotesTable> {
  $$HabitNotesTableOrderingComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  ColumnOrderings<int> get id => $composableBuilder(
    column: $table.id,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<int> get habitId => $composableBuilder(
    column: $table.habitId,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get dayKey => $composableBuilder(
    column: $table.dayKey,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get body => $composableBuilder(
    column: $table.body,
    builder: (column) => ColumnOrderings(column),
  );
}

class $$HabitNotesTableAnnotationComposer
    extends Composer<_$AppDatabase, $HabitNotesTable> {
  $$HabitNotesTableAnnotationComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  GeneratedColumn<int> get id =>
      $composableBuilder(column: $table.id, builder: (column) => column);

  GeneratedColumn<int> get habitId =>
      $composableBuilder(column: $table.habitId, builder: (column) => column);

  GeneratedColumn<String> get dayKey =>
      $composableBuilder(column: $table.dayKey, builder: (column) => column);

  GeneratedColumn<String> get body =>
      $composableBuilder(column: $table.body, builder: (column) => column);
}

class $$HabitNotesTableTableManager
    extends
        RootTableManager<
          _$AppDatabase,
          $HabitNotesTable,
          HabitNote,
          $$HabitNotesTableFilterComposer,
          $$HabitNotesTableOrderingComposer,
          $$HabitNotesTableAnnotationComposer,
          $$HabitNotesTableCreateCompanionBuilder,
          $$HabitNotesTableUpdateCompanionBuilder,
          (
            HabitNote,
            BaseReferences<_$AppDatabase, $HabitNotesTable, HabitNote>,
          ),
          HabitNote,
          PrefetchHooks Function()
        > {
  $$HabitNotesTableTableManager(_$AppDatabase db, $HabitNotesTable table)
    : super(
        TableManagerState(
          db: db,
          table: table,
          createFilteringComposer: () =>
              $$HabitNotesTableFilterComposer($db: db, $table: table),
          createOrderingComposer: () =>
              $$HabitNotesTableOrderingComposer($db: db, $table: table),
          createComputedFieldComposer: () =>
              $$HabitNotesTableAnnotationComposer($db: db, $table: table),
          updateCompanionCallback:
              ({
                Value<int> id = const Value.absent(),
                Value<int> habitId = const Value.absent(),
                Value<String> dayKey = const Value.absent(),
                Value<String> body = const Value.absent(),
              }) => HabitNotesCompanion(
                id: id,
                habitId: habitId,
                dayKey: dayKey,
                body: body,
              ),
          createCompanionCallback:
              ({
                Value<int> id = const Value.absent(),
                required int habitId,
                required String dayKey,
                required String body,
              }) => HabitNotesCompanion.insert(
                id: id,
                habitId: habitId,
                dayKey: dayKey,
                body: body,
              ),
          withReferenceMapper: (p0) => p0
              .map(
                (e) => (
                  e.readTable<$HabitNotesTable, HabitNote>(table),
                  BaseReferences<_$AppDatabase, $HabitNotesTable, HabitNote>(
                    db,
                    table,
                    e,
                  ),
                ),
              )
              .toList(),
          prefetchHooksCallback: null,
        ),
      );
}

typedef $$HabitNotesTableProcessedTableManager =
    ProcessedTableManager<
      _$AppDatabase,
      $HabitNotesTable,
      HabitNote,
      $$HabitNotesTableFilterComposer,
      $$HabitNotesTableOrderingComposer,
      $$HabitNotesTableAnnotationComposer,
      $$HabitNotesTableCreateCompanionBuilder,
      $$HabitNotesTableUpdateCompanionBuilder,
      (HabitNote, BaseReferences<_$AppDatabase, $HabitNotesTable, HabitNote>),
      HabitNote,
      PrefetchHooks Function()
    >;
typedef $$WidgetOperationsTableCreateCompanionBuilder =
    WidgetOperationsCompanion Function({
      required String operationId,
      required DateTime createdAt,
      Value<int> rowid,
    });
typedef $$WidgetOperationsTableUpdateCompanionBuilder =
    WidgetOperationsCompanion Function({
      Value<String> operationId,
      Value<DateTime> createdAt,
      Value<int> rowid,
    });

class $$WidgetOperationsTableFilterComposer
    extends Composer<_$AppDatabase, $WidgetOperationsTable> {
  $$WidgetOperationsTableFilterComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  ColumnFilters<String> get operationId => $composableBuilder(
    column: $table.operationId,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<DateTime> get createdAt => $composableBuilder(
    column: $table.createdAt,
    builder: (column) => ColumnFilters(column),
  );
}

class $$WidgetOperationsTableOrderingComposer
    extends Composer<_$AppDatabase, $WidgetOperationsTable> {
  $$WidgetOperationsTableOrderingComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  ColumnOrderings<String> get operationId => $composableBuilder(
    column: $table.operationId,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<DateTime> get createdAt => $composableBuilder(
    column: $table.createdAt,
    builder: (column) => ColumnOrderings(column),
  );
}

class $$WidgetOperationsTableAnnotationComposer
    extends Composer<_$AppDatabase, $WidgetOperationsTable> {
  $$WidgetOperationsTableAnnotationComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  GeneratedColumn<String> get operationId => $composableBuilder(
    column: $table.operationId,
    builder: (column) => column,
  );

  GeneratedColumn<DateTime> get createdAt =>
      $composableBuilder(column: $table.createdAt, builder: (column) => column);
}

class $$WidgetOperationsTableTableManager
    extends
        RootTableManager<
          _$AppDatabase,
          $WidgetOperationsTable,
          WidgetOperation,
          $$WidgetOperationsTableFilterComposer,
          $$WidgetOperationsTableOrderingComposer,
          $$WidgetOperationsTableAnnotationComposer,
          $$WidgetOperationsTableCreateCompanionBuilder,
          $$WidgetOperationsTableUpdateCompanionBuilder,
          (
            WidgetOperation,
            BaseReferences<
              _$AppDatabase,
              $WidgetOperationsTable,
              WidgetOperation
            >,
          ),
          WidgetOperation,
          PrefetchHooks Function()
        > {
  $$WidgetOperationsTableTableManager(
    _$AppDatabase db,
    $WidgetOperationsTable table,
  ) : super(
        TableManagerState(
          db: db,
          table: table,
          createFilteringComposer: () =>
              $$WidgetOperationsTableFilterComposer($db: db, $table: table),
          createOrderingComposer: () =>
              $$WidgetOperationsTableOrderingComposer($db: db, $table: table),
          createComputedFieldComposer: () =>
              $$WidgetOperationsTableAnnotationComposer($db: db, $table: table),
          updateCompanionCallback:
              ({
                Value<String> operationId = const Value.absent(),
                Value<DateTime> createdAt = const Value.absent(),
                Value<int> rowid = const Value.absent(),
              }) => WidgetOperationsCompanion(
                operationId: operationId,
                createdAt: createdAt,
                rowid: rowid,
              ),
          createCompanionCallback:
              ({
                required String operationId,
                required DateTime createdAt,
                Value<int> rowid = const Value.absent(),
              }) => WidgetOperationsCompanion.insert(
                operationId: operationId,
                createdAt: createdAt,
                rowid: rowid,
              ),
          withReferenceMapper: (p0) => p0
              .map(
                (e) => (
                  e.readTable<$WidgetOperationsTable, WidgetOperation>(table),
                  BaseReferences<
                    _$AppDatabase,
                    $WidgetOperationsTable,
                    WidgetOperation
                  >(db, table, e),
                ),
              )
              .toList(),
          prefetchHooksCallback: null,
        ),
      );
}

typedef $$WidgetOperationsTableProcessedTableManager =
    ProcessedTableManager<
      _$AppDatabase,
      $WidgetOperationsTable,
      WidgetOperation,
      $$WidgetOperationsTableFilterComposer,
      $$WidgetOperationsTableOrderingComposer,
      $$WidgetOperationsTableAnnotationComposer,
      $$WidgetOperationsTableCreateCompanionBuilder,
      $$WidgetOperationsTableUpdateCompanionBuilder,
      (
        WidgetOperation,
        BaseReferences<_$AppDatabase, $WidgetOperationsTable, WidgetOperation>,
      ),
      WidgetOperation,
      PrefetchHooks Function()
    >;

class $AppDatabaseManager {
  final _$AppDatabase _db;
  $AppDatabaseManager(this._db);
  $$CategoriesTableTableManager get categories =>
      $$CategoriesTableTableManager(_db, _db.categories);
  $$HabitsTableTableManager get habits =>
      $$HabitsTableTableManager(_db, _db.habits);
  $$ChecksTableTableManager get checks =>
      $$ChecksTableTableManager(_db, _db.checks);
  $$PreferencesTableTableManager get preferences =>
      $$PreferencesTableTableManager(_db, _db.preferences);
  $$HabitNotesTableTableManager get habitNotes =>
      $$HabitNotesTableTableManager(_db, _db.habitNotes);
  $$WidgetOperationsTableTableManager get widgetOperations =>
      $$WidgetOperationsTableTableManager(_db, _db.widgetOperations);
}
