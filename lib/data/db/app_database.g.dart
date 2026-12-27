// GENERATED CODE - DO NOT MODIFY BY HAND

part of 'app_database.dart';

// ignore_for_file: type=lint
class $SpacesTable extends Spaces with TableInfo<$SpacesTable, Space> {
  @override
  final GeneratedDatabase attachedDatabase;
  final String? _alias;
  $SpacesTable(this.attachedDatabase, [this._alias]);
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
    additionalChecks: GeneratedColumn.checkTextLength(
      minTextLength: 1,
      maxTextLength: 80,
    ),
    type: DriftSqlType.string,
    requiredDuringInsert: true,
  );
  @override
  late final GeneratedColumnWithTypeConverter<LightLevel, String> lightLevel =
      GeneratedColumn<String>(
        'light_level',
        aliasedName,
        false,
        type: DriftSqlType.string,
        requiredDuringInsert: true,
      ).withConverter<LightLevel>($SpacesTable.$converterlightLevel);
  static const VerificationMeta _airflowNoteMeta = const VerificationMeta(
    'airflowNote',
  );
  @override
  late final GeneratedColumn<String> airflowNote = GeneratedColumn<String>(
    'airflow_note',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: false,
    defaultValue: const Constant(''),
  );
  static const VerificationMeta _measuredLuxMeta = const VerificationMeta(
    'measuredLux',
  );
  @override
  late final GeneratedColumn<int> measuredLux = GeneratedColumn<int>(
    'measured_lux',
    aliasedName,
    true,
    type: DriftSqlType.int,
    requiredDuringInsert: false,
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
  static const VerificationMeta _createdAtMeta = const VerificationMeta(
    'createdAt',
  );
  @override
  late final GeneratedColumn<DateTime> createdAt = GeneratedColumn<DateTime>(
    'created_at',
    aliasedName,
    false,
    type: DriftSqlType.dateTime,
    requiredDuringInsert: false,
    defaultValue: currentDateAndTime,
  );
  @override
  List<GeneratedColumn> get $columns => [
    id,
    name,
    lightLevel,
    airflowNote,
    measuredLux,
    sortOrder,
    createdAt,
  ];
  @override
  String get aliasedName => _alias ?? actualTableName;
  @override
  String get actualTableName => $name;
  static const String $name = 'spaces';
  @override
  VerificationContext validateIntegrity(
    Insertable<Space> instance, {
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
    if (data.containsKey('airflow_note')) {
      context.handle(
        _airflowNoteMeta,
        airflowNote.isAcceptableOrUnknown(
          data['airflow_note']!,
          _airflowNoteMeta,
        ),
      );
    }
    if (data.containsKey('measured_lux')) {
      context.handle(
        _measuredLuxMeta,
        measuredLux.isAcceptableOrUnknown(
          data['measured_lux']!,
          _measuredLuxMeta,
        ),
      );
    }
    if (data.containsKey('sort_order')) {
      context.handle(
        _sortOrderMeta,
        sortOrder.isAcceptableOrUnknown(data['sort_order']!, _sortOrderMeta),
      );
    }
    if (data.containsKey('created_at')) {
      context.handle(
        _createdAtMeta,
        createdAt.isAcceptableOrUnknown(data['created_at']!, _createdAtMeta),
      );
    }
    return context;
  }

  @override
  Set<GeneratedColumn> get $primaryKey => {id};
  @override
  Space map(Map<String, dynamic> data, {String? tablePrefix}) {
    final effectivePrefix = tablePrefix != null ? '$tablePrefix.' : '';
    return Space(
      id: attachedDatabase.typeMapping.read(
        DriftSqlType.int,
        data['${effectivePrefix}id'],
      )!,
      name: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}name'],
      )!,
      lightLevel: $SpacesTable.$converterlightLevel.fromSql(
        attachedDatabase.typeMapping.read(
          DriftSqlType.string,
          data['${effectivePrefix}light_level'],
        )!,
      ),
      airflowNote: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}airflow_note'],
      )!,
      measuredLux: attachedDatabase.typeMapping.read(
        DriftSqlType.int,
        data['${effectivePrefix}measured_lux'],
      ),
      sortOrder: attachedDatabase.typeMapping.read(
        DriftSqlType.int,
        data['${effectivePrefix}sort_order'],
      )!,
      createdAt: attachedDatabase.typeMapping.read(
        DriftSqlType.dateTime,
        data['${effectivePrefix}created_at'],
      )!,
    );
  }

  @override
  $SpacesTable createAlias(String alias) {
    return $SpacesTable(attachedDatabase, alias);
  }

  static JsonTypeConverter2<LightLevel, String, String> $converterlightLevel =
      const EnumNameConverter<LightLevel>(LightLevel.values);
}

class Space extends DataClass implements Insertable<Space> {
  final int id;
  final String name;
  final LightLevel lightLevel;
  final String airflowNote;
  final int? measuredLux;
  final int sortOrder;
  final DateTime createdAt;
  const Space({
    required this.id,
    required this.name,
    required this.lightLevel,
    required this.airflowNote,
    this.measuredLux,
    required this.sortOrder,
    required this.createdAt,
  });
  @override
  Map<String, Expression> toColumns(bool nullToAbsent) {
    final map = <String, Expression>{};
    map['id'] = Variable<int>(id);
    map['name'] = Variable<String>(name);
    {
      map['light_level'] = Variable<String>(
        $SpacesTable.$converterlightLevel.toSql(lightLevel),
      );
    }
    map['airflow_note'] = Variable<String>(airflowNote);
    if (!nullToAbsent || measuredLux != null) {
      map['measured_lux'] = Variable<int>(measuredLux);
    }
    map['sort_order'] = Variable<int>(sortOrder);
    map['created_at'] = Variable<DateTime>(createdAt);
    return map;
  }

  SpacesCompanion toCompanion(bool nullToAbsent) {
    return SpacesCompanion(
      id: Value(id),
      name: Value(name),
      lightLevel: Value(lightLevel),
      airflowNote: Value(airflowNote),
      measuredLux: measuredLux == null && nullToAbsent
          ? const Value.absent()
          : Value(measuredLux),
      sortOrder: Value(sortOrder),
      createdAt: Value(createdAt),
    );
  }

  factory Space.fromJson(
    Map<String, dynamic> json, {
    ValueSerializer? serializer,
  }) {
    serializer ??= driftRuntimeOptions.defaultSerializer;
    return Space(
      id: serializer.fromJson<int>(json['id']),
      name: serializer.fromJson<String>(json['name']),
      lightLevel: $SpacesTable.$converterlightLevel.fromJson(
        serializer.fromJson<String>(json['lightLevel']),
      ),
      airflowNote: serializer.fromJson<String>(json['airflowNote']),
      measuredLux: serializer.fromJson<int?>(json['measuredLux']),
      sortOrder: serializer.fromJson<int>(json['sortOrder']),
      createdAt: serializer.fromJson<DateTime>(json['createdAt']),
    );
  }
  @override
  Map<String, dynamic> toJson({ValueSerializer? serializer}) {
    serializer ??= driftRuntimeOptions.defaultSerializer;
    return <String, dynamic>{
      'id': serializer.toJson<int>(id),
      'name': serializer.toJson<String>(name),
      'lightLevel': serializer.toJson<String>(
        $SpacesTable.$converterlightLevel.toJson(lightLevel),
      ),
      'airflowNote': serializer.toJson<String>(airflowNote),
      'measuredLux': serializer.toJson<int?>(measuredLux),
      'sortOrder': serializer.toJson<int>(sortOrder),
      'createdAt': serializer.toJson<DateTime>(createdAt),
    };
  }

  Space copyWith({
    int? id,
    String? name,
    LightLevel? lightLevel,
    String? airflowNote,
    Value<int?> measuredLux = const Value.absent(),
    int? sortOrder,
    DateTime? createdAt,
  }) => Space(
    id: id ?? this.id,
    name: name ?? this.name,
    lightLevel: lightLevel ?? this.lightLevel,
    airflowNote: airflowNote ?? this.airflowNote,
    measuredLux: measuredLux.present ? measuredLux.value : this.measuredLux,
    sortOrder: sortOrder ?? this.sortOrder,
    createdAt: createdAt ?? this.createdAt,
  );
  Space copyWithCompanion(SpacesCompanion data) {
    return Space(
      id: data.id.present ? data.id.value : this.id,
      name: data.name.present ? data.name.value : this.name,
      lightLevel: data.lightLevel.present
          ? data.lightLevel.value
          : this.lightLevel,
      airflowNote: data.airflowNote.present
          ? data.airflowNote.value
          : this.airflowNote,
      measuredLux: data.measuredLux.present
          ? data.measuredLux.value
          : this.measuredLux,
      sortOrder: data.sortOrder.present ? data.sortOrder.value : this.sortOrder,
      createdAt: data.createdAt.present ? data.createdAt.value : this.createdAt,
    );
  }

  @override
  String toString() {
    return (StringBuffer('Space(')
          ..write('id: $id, ')
          ..write('name: $name, ')
          ..write('lightLevel: $lightLevel, ')
          ..write('airflowNote: $airflowNote, ')
          ..write('measuredLux: $measuredLux, ')
          ..write('sortOrder: $sortOrder, ')
          ..write('createdAt: $createdAt')
          ..write(')'))
        .toString();
  }

  @override
  int get hashCode => Object.hash(
    id,
    name,
    lightLevel,
    airflowNote,
    measuredLux,
    sortOrder,
    createdAt,
  );
  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      (other is Space &&
          other.id == this.id &&
          other.name == this.name &&
          other.lightLevel == this.lightLevel &&
          other.airflowNote == this.airflowNote &&
          other.measuredLux == this.measuredLux &&
          other.sortOrder == this.sortOrder &&
          other.createdAt == this.createdAt);
}

class SpacesCompanion extends UpdateCompanion<Space> {
  final Value<int> id;
  final Value<String> name;
  final Value<LightLevel> lightLevel;
  final Value<String> airflowNote;
  final Value<int?> measuredLux;
  final Value<int> sortOrder;
  final Value<DateTime> createdAt;
  const SpacesCompanion({
    this.id = const Value.absent(),
    this.name = const Value.absent(),
    this.lightLevel = const Value.absent(),
    this.airflowNote = const Value.absent(),
    this.measuredLux = const Value.absent(),
    this.sortOrder = const Value.absent(),
    this.createdAt = const Value.absent(),
  });
  SpacesCompanion.insert({
    this.id = const Value.absent(),
    required String name,
    required LightLevel lightLevel,
    this.airflowNote = const Value.absent(),
    this.measuredLux = const Value.absent(),
    this.sortOrder = const Value.absent(),
    this.createdAt = const Value.absent(),
  }) : name = Value(name),
       lightLevel = Value(lightLevel);
  static Insertable<Space> custom({
    Expression<int>? id,
    Expression<String>? name,
    Expression<String>? lightLevel,
    Expression<String>? airflowNote,
    Expression<int>? measuredLux,
    Expression<int>? sortOrder,
    Expression<DateTime>? createdAt,
  }) {
    return RawValuesInsertable({
      if (id != null) 'id': id,
      if (name != null) 'name': name,
      if (lightLevel != null) 'light_level': lightLevel,
      if (airflowNote != null) 'airflow_note': airflowNote,
      if (measuredLux != null) 'measured_lux': measuredLux,
      if (sortOrder != null) 'sort_order': sortOrder,
      if (createdAt != null) 'created_at': createdAt,
    });
  }

  SpacesCompanion copyWith({
    Value<int>? id,
    Value<String>? name,
    Value<LightLevel>? lightLevel,
    Value<String>? airflowNote,
    Value<int?>? measuredLux,
    Value<int>? sortOrder,
    Value<DateTime>? createdAt,
  }) {
    return SpacesCompanion(
      id: id ?? this.id,
      name: name ?? this.name,
      lightLevel: lightLevel ?? this.lightLevel,
      airflowNote: airflowNote ?? this.airflowNote,
      measuredLux: measuredLux ?? this.measuredLux,
      sortOrder: sortOrder ?? this.sortOrder,
      createdAt: createdAt ?? this.createdAt,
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
    if (lightLevel.present) {
      map['light_level'] = Variable<String>(
        $SpacesTable.$converterlightLevel.toSql(lightLevel.value),
      );
    }
    if (airflowNote.present) {
      map['airflow_note'] = Variable<String>(airflowNote.value);
    }
    if (measuredLux.present) {
      map['measured_lux'] = Variable<int>(measuredLux.value);
    }
    if (sortOrder.present) {
      map['sort_order'] = Variable<int>(sortOrder.value);
    }
    if (createdAt.present) {
      map['created_at'] = Variable<DateTime>(createdAt.value);
    }
    return map;
  }

  @override
  String toString() {
    return (StringBuffer('SpacesCompanion(')
          ..write('id: $id, ')
          ..write('name: $name, ')
          ..write('lightLevel: $lightLevel, ')
          ..write('airflowNote: $airflowNote, ')
          ..write('measuredLux: $measuredLux, ')
          ..write('sortOrder: $sortOrder, ')
          ..write('createdAt: $createdAt')
          ..write(')'))
        .toString();
  }
}

class $SoilMixesTable extends SoilMixes
    with TableInfo<$SoilMixesTable, SoilMix> {
  @override
  final GeneratedDatabase attachedDatabase;
  final String? _alias;
  $SoilMixesTable(this.attachedDatabase, [this._alias]);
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
    additionalChecks: GeneratedColumn.checkTextLength(
      minTextLength: 1,
      maxTextLength: 100,
    ),
    type: DriftSqlType.string,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _notesMeta = const VerificationMeta('notes');
  @override
  late final GeneratedColumn<String> notes = GeneratedColumn<String>(
    'notes',
    aliasedName,
    true,
    type: DriftSqlType.string,
    requiredDuringInsert: false,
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
    requiredDuringInsert: false,
    defaultValue: currentDateAndTime,
  );
  @override
  List<GeneratedColumn> get $columns => [id, name, notes, createdAt];
  @override
  String get aliasedName => _alias ?? actualTableName;
  @override
  String get actualTableName => $name;
  static const String $name = 'soil_mixes';
  @override
  VerificationContext validateIntegrity(
    Insertable<SoilMix> instance, {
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
    if (data.containsKey('notes')) {
      context.handle(
        _notesMeta,
        notes.isAcceptableOrUnknown(data['notes']!, _notesMeta),
      );
    }
    if (data.containsKey('created_at')) {
      context.handle(
        _createdAtMeta,
        createdAt.isAcceptableOrUnknown(data['created_at']!, _createdAtMeta),
      );
    }
    return context;
  }

  @override
  Set<GeneratedColumn> get $primaryKey => {id};
  @override
  SoilMix map(Map<String, dynamic> data, {String? tablePrefix}) {
    final effectivePrefix = tablePrefix != null ? '$tablePrefix.' : '';
    return SoilMix(
      id: attachedDatabase.typeMapping.read(
        DriftSqlType.int,
        data['${effectivePrefix}id'],
      )!,
      name: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}name'],
      )!,
      notes: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}notes'],
      ),
      createdAt: attachedDatabase.typeMapping.read(
        DriftSqlType.dateTime,
        data['${effectivePrefix}created_at'],
      )!,
    );
  }

  @override
  $SoilMixesTable createAlias(String alias) {
    return $SoilMixesTable(attachedDatabase, alias);
  }
}

class SoilMix extends DataClass implements Insertable<SoilMix> {
  final int id;
  final String name;
  final String? notes;
  final DateTime createdAt;
  const SoilMix({
    required this.id,
    required this.name,
    this.notes,
    required this.createdAt,
  });
  @override
  Map<String, Expression> toColumns(bool nullToAbsent) {
    final map = <String, Expression>{};
    map['id'] = Variable<int>(id);
    map['name'] = Variable<String>(name);
    if (!nullToAbsent || notes != null) {
      map['notes'] = Variable<String>(notes);
    }
    map['created_at'] = Variable<DateTime>(createdAt);
    return map;
  }

  SoilMixesCompanion toCompanion(bool nullToAbsent) {
    return SoilMixesCompanion(
      id: Value(id),
      name: Value(name),
      notes: notes == null && nullToAbsent
          ? const Value.absent()
          : Value(notes),
      createdAt: Value(createdAt),
    );
  }

  factory SoilMix.fromJson(
    Map<String, dynamic> json, {
    ValueSerializer? serializer,
  }) {
    serializer ??= driftRuntimeOptions.defaultSerializer;
    return SoilMix(
      id: serializer.fromJson<int>(json['id']),
      name: serializer.fromJson<String>(json['name']),
      notes: serializer.fromJson<String?>(json['notes']),
      createdAt: serializer.fromJson<DateTime>(json['createdAt']),
    );
  }
  @override
  Map<String, dynamic> toJson({ValueSerializer? serializer}) {
    serializer ??= driftRuntimeOptions.defaultSerializer;
    return <String, dynamic>{
      'id': serializer.toJson<int>(id),
      'name': serializer.toJson<String>(name),
      'notes': serializer.toJson<String?>(notes),
      'createdAt': serializer.toJson<DateTime>(createdAt),
    };
  }

  SoilMix copyWith({
    int? id,
    String? name,
    Value<String?> notes = const Value.absent(),
    DateTime? createdAt,
  }) => SoilMix(
    id: id ?? this.id,
    name: name ?? this.name,
    notes: notes.present ? notes.value : this.notes,
    createdAt: createdAt ?? this.createdAt,
  );
  SoilMix copyWithCompanion(SoilMixesCompanion data) {
    return SoilMix(
      id: data.id.present ? data.id.value : this.id,
      name: data.name.present ? data.name.value : this.name,
      notes: data.notes.present ? data.notes.value : this.notes,
      createdAt: data.createdAt.present ? data.createdAt.value : this.createdAt,
    );
  }

  @override
  String toString() {
    return (StringBuffer('SoilMix(')
          ..write('id: $id, ')
          ..write('name: $name, ')
          ..write('notes: $notes, ')
          ..write('createdAt: $createdAt')
          ..write(')'))
        .toString();
  }

  @override
  int get hashCode => Object.hash(id, name, notes, createdAt);
  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      (other is SoilMix &&
          other.id == this.id &&
          other.name == this.name &&
          other.notes == this.notes &&
          other.createdAt == this.createdAt);
}

class SoilMixesCompanion extends UpdateCompanion<SoilMix> {
  final Value<int> id;
  final Value<String> name;
  final Value<String?> notes;
  final Value<DateTime> createdAt;
  const SoilMixesCompanion({
    this.id = const Value.absent(),
    this.name = const Value.absent(),
    this.notes = const Value.absent(),
    this.createdAt = const Value.absent(),
  });
  SoilMixesCompanion.insert({
    this.id = const Value.absent(),
    required String name,
    this.notes = const Value.absent(),
    this.createdAt = const Value.absent(),
  }) : name = Value(name);
  static Insertable<SoilMix> custom({
    Expression<int>? id,
    Expression<String>? name,
    Expression<String>? notes,
    Expression<DateTime>? createdAt,
  }) {
    return RawValuesInsertable({
      if (id != null) 'id': id,
      if (name != null) 'name': name,
      if (notes != null) 'notes': notes,
      if (createdAt != null) 'created_at': createdAt,
    });
  }

  SoilMixesCompanion copyWith({
    Value<int>? id,
    Value<String>? name,
    Value<String?>? notes,
    Value<DateTime>? createdAt,
  }) {
    return SoilMixesCompanion(
      id: id ?? this.id,
      name: name ?? this.name,
      notes: notes ?? this.notes,
      createdAt: createdAt ?? this.createdAt,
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
    if (notes.present) {
      map['notes'] = Variable<String>(notes.value);
    }
    if (createdAt.present) {
      map['created_at'] = Variable<DateTime>(createdAt.value);
    }
    return map;
  }

  @override
  String toString() {
    return (StringBuffer('SoilMixesCompanion(')
          ..write('id: $id, ')
          ..write('name: $name, ')
          ..write('notes: $notes, ')
          ..write('createdAt: $createdAt')
          ..write(')'))
        .toString();
  }
}

class $SoilMixIngredientsTable extends SoilMixIngredients
    with TableInfo<$SoilMixIngredientsTable, SoilMixIngredient> {
  @override
  final GeneratedDatabase attachedDatabase;
  final String? _alias;
  $SoilMixIngredientsTable(this.attachedDatabase, [this._alias]);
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
  static const VerificationMeta _mixIdMeta = const VerificationMeta('mixId');
  @override
  late final GeneratedColumn<int> mixId = GeneratedColumn<int>(
    'mix_id',
    aliasedName,
    false,
    type: DriftSqlType.int,
    requiredDuringInsert: true,
    defaultConstraints: GeneratedColumn.constraintIsAlways(
      'REFERENCES soil_mixes (id) ON DELETE CASCADE',
    ),
  );
  static const VerificationMeta _ingredientNameMeta = const VerificationMeta(
    'ingredientName',
  );
  @override
  late final GeneratedColumn<String> ingredientName = GeneratedColumn<String>(
    'ingredient_name',
    aliasedName,
    false,
    additionalChecks: GeneratedColumn.checkTextLength(
      minTextLength: 1,
      maxTextLength: 80,
    ),
    type: DriftSqlType.string,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _percentageMeta = const VerificationMeta(
    'percentage',
  );
  @override
  late final GeneratedColumn<int> percentage = GeneratedColumn<int>(
    'percentage',
    aliasedName,
    false,
    type: DriftSqlType.int,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _colorHexMeta = const VerificationMeta(
    'colorHex',
  );
  @override
  late final GeneratedColumn<String> colorHex = GeneratedColumn<String>(
    'color_hex',
    aliasedName,
    false,
    additionalChecks: GeneratedColumn.checkTextLength(
      minTextLength: 4,
      maxTextLength: 9,
    ),
    type: DriftSqlType.string,
    requiredDuringInsert: true,
  );
  @override
  List<GeneratedColumn> get $columns => [
    id,
    mixId,
    ingredientName,
    percentage,
    colorHex,
  ];
  @override
  String get aliasedName => _alias ?? actualTableName;
  @override
  String get actualTableName => $name;
  static const String $name = 'soil_mix_ingredients';
  @override
  VerificationContext validateIntegrity(
    Insertable<SoilMixIngredient> instance, {
    bool isInserting = false,
  }) {
    final context = VerificationContext();
    final data = instance.toColumns(true);
    if (data.containsKey('id')) {
      context.handle(_idMeta, id.isAcceptableOrUnknown(data['id']!, _idMeta));
    }
    if (data.containsKey('mix_id')) {
      context.handle(
        _mixIdMeta,
        mixId.isAcceptableOrUnknown(data['mix_id']!, _mixIdMeta),
      );
    } else if (isInserting) {
      context.missing(_mixIdMeta);
    }
    if (data.containsKey('ingredient_name')) {
      context.handle(
        _ingredientNameMeta,
        ingredientName.isAcceptableOrUnknown(
          data['ingredient_name']!,
          _ingredientNameMeta,
        ),
      );
    } else if (isInserting) {
      context.missing(_ingredientNameMeta);
    }
    if (data.containsKey('percentage')) {
      context.handle(
        _percentageMeta,
        percentage.isAcceptableOrUnknown(data['percentage']!, _percentageMeta),
      );
    } else if (isInserting) {
      context.missing(_percentageMeta);
    }
    if (data.containsKey('color_hex')) {
      context.handle(
        _colorHexMeta,
        colorHex.isAcceptableOrUnknown(data['color_hex']!, _colorHexMeta),
      );
    } else if (isInserting) {
      context.missing(_colorHexMeta);
    }
    return context;
  }

  @override
  Set<GeneratedColumn> get $primaryKey => {id};
  @override
  SoilMixIngredient map(Map<String, dynamic> data, {String? tablePrefix}) {
    final effectivePrefix = tablePrefix != null ? '$tablePrefix.' : '';
    return SoilMixIngredient(
      id: attachedDatabase.typeMapping.read(
        DriftSqlType.int,
        data['${effectivePrefix}id'],
      )!,
      mixId: attachedDatabase.typeMapping.read(
        DriftSqlType.int,
        data['${effectivePrefix}mix_id'],
      )!,
      ingredientName: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}ingredient_name'],
      )!,
      percentage: attachedDatabase.typeMapping.read(
        DriftSqlType.int,
        data['${effectivePrefix}percentage'],
      )!,
      colorHex: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}color_hex'],
      )!,
    );
  }

  @override
  $SoilMixIngredientsTable createAlias(String alias) {
    return $SoilMixIngredientsTable(attachedDatabase, alias);
  }
}

class SoilMixIngredient extends DataClass
    implements Insertable<SoilMixIngredient> {
  final int id;
  final int mixId;
  final String ingredientName;
  final int percentage;
  final String colorHex;
  const SoilMixIngredient({
    required this.id,
    required this.mixId,
    required this.ingredientName,
    required this.percentage,
    required this.colorHex,
  });
  @override
  Map<String, Expression> toColumns(bool nullToAbsent) {
    final map = <String, Expression>{};
    map['id'] = Variable<int>(id);
    map['mix_id'] = Variable<int>(mixId);
    map['ingredient_name'] = Variable<String>(ingredientName);
    map['percentage'] = Variable<int>(percentage);
    map['color_hex'] = Variable<String>(colorHex);
    return map;
  }

  SoilMixIngredientsCompanion toCompanion(bool nullToAbsent) {
    return SoilMixIngredientsCompanion(
      id: Value(id),
      mixId: Value(mixId),
      ingredientName: Value(ingredientName),
      percentage: Value(percentage),
      colorHex: Value(colorHex),
    );
  }

  factory SoilMixIngredient.fromJson(
    Map<String, dynamic> json, {
    ValueSerializer? serializer,
  }) {
    serializer ??= driftRuntimeOptions.defaultSerializer;
    return SoilMixIngredient(
      id: serializer.fromJson<int>(json['id']),
      mixId: serializer.fromJson<int>(json['mixId']),
      ingredientName: serializer.fromJson<String>(json['ingredientName']),
      percentage: serializer.fromJson<int>(json['percentage']),
      colorHex: serializer.fromJson<String>(json['colorHex']),
    );
  }
  @override
  Map<String, dynamic> toJson({ValueSerializer? serializer}) {
    serializer ??= driftRuntimeOptions.defaultSerializer;
    return <String, dynamic>{
      'id': serializer.toJson<int>(id),
      'mixId': serializer.toJson<int>(mixId),
      'ingredientName': serializer.toJson<String>(ingredientName),
      'percentage': serializer.toJson<int>(percentage),
      'colorHex': serializer.toJson<String>(colorHex),
    };
  }

  SoilMixIngredient copyWith({
    int? id,
    int? mixId,
    String? ingredientName,
    int? percentage,
    String? colorHex,
  }) => SoilMixIngredient(
    id: id ?? this.id,
    mixId: mixId ?? this.mixId,
    ingredientName: ingredientName ?? this.ingredientName,
    percentage: percentage ?? this.percentage,
    colorHex: colorHex ?? this.colorHex,
  );
  SoilMixIngredient copyWithCompanion(SoilMixIngredientsCompanion data) {
    return SoilMixIngredient(
      id: data.id.present ? data.id.value : this.id,
      mixId: data.mixId.present ? data.mixId.value : this.mixId,
      ingredientName: data.ingredientName.present
          ? data.ingredientName.value
          : this.ingredientName,
      percentage: data.percentage.present
          ? data.percentage.value
          : this.percentage,
      colorHex: data.colorHex.present ? data.colorHex.value : this.colorHex,
    );
  }

  @override
  String toString() {
    return (StringBuffer('SoilMixIngredient(')
          ..write('id: $id, ')
          ..write('mixId: $mixId, ')
          ..write('ingredientName: $ingredientName, ')
          ..write('percentage: $percentage, ')
          ..write('colorHex: $colorHex')
          ..write(')'))
        .toString();
  }

  @override
  int get hashCode =>
      Object.hash(id, mixId, ingredientName, percentage, colorHex);
  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      (other is SoilMixIngredient &&
          other.id == this.id &&
          other.mixId == this.mixId &&
          other.ingredientName == this.ingredientName &&
          other.percentage == this.percentage &&
          other.colorHex == this.colorHex);
}

class SoilMixIngredientsCompanion extends UpdateCompanion<SoilMixIngredient> {
  final Value<int> id;
  final Value<int> mixId;
  final Value<String> ingredientName;
  final Value<int> percentage;
  final Value<String> colorHex;
  const SoilMixIngredientsCompanion({
    this.id = const Value.absent(),
    this.mixId = const Value.absent(),
    this.ingredientName = const Value.absent(),
    this.percentage = const Value.absent(),
    this.colorHex = const Value.absent(),
  });
  SoilMixIngredientsCompanion.insert({
    this.id = const Value.absent(),
    required int mixId,
    required String ingredientName,
    required int percentage,
    required String colorHex,
  }) : mixId = Value(mixId),
       ingredientName = Value(ingredientName),
       percentage = Value(percentage),
       colorHex = Value(colorHex);
  static Insertable<SoilMixIngredient> custom({
    Expression<int>? id,
    Expression<int>? mixId,
    Expression<String>? ingredientName,
    Expression<int>? percentage,
    Expression<String>? colorHex,
  }) {
    return RawValuesInsertable({
      if (id != null) 'id': id,
      if (mixId != null) 'mix_id': mixId,
      if (ingredientName != null) 'ingredient_name': ingredientName,
      if (percentage != null) 'percentage': percentage,
      if (colorHex != null) 'color_hex': colorHex,
    });
  }

  SoilMixIngredientsCompanion copyWith({
    Value<int>? id,
    Value<int>? mixId,
    Value<String>? ingredientName,
    Value<int>? percentage,
    Value<String>? colorHex,
  }) {
    return SoilMixIngredientsCompanion(
      id: id ?? this.id,
      mixId: mixId ?? this.mixId,
      ingredientName: ingredientName ?? this.ingredientName,
      percentage: percentage ?? this.percentage,
      colorHex: colorHex ?? this.colorHex,
    );
  }

  @override
  Map<String, Expression> toColumns(bool nullToAbsent) {
    final map = <String, Expression>{};
    if (id.present) {
      map['id'] = Variable<int>(id.value);
    }
    if (mixId.present) {
      map['mix_id'] = Variable<int>(mixId.value);
    }
    if (ingredientName.present) {
      map['ingredient_name'] = Variable<String>(ingredientName.value);
    }
    if (percentage.present) {
      map['percentage'] = Variable<int>(percentage.value);
    }
    if (colorHex.present) {
      map['color_hex'] = Variable<String>(colorHex.value);
    }
    return map;
  }

  @override
  String toString() {
    return (StringBuffer('SoilMixIngredientsCompanion(')
          ..write('id: $id, ')
          ..write('mixId: $mixId, ')
          ..write('ingredientName: $ingredientName, ')
          ..write('percentage: $percentage, ')
          ..write('colorHex: $colorHex')
          ..write(')'))
        .toString();
  }
}

class $FertilizersTable extends Fertilizers
    with TableInfo<$FertilizersTable, Fertilizer> {
  @override
  final GeneratedDatabase attachedDatabase;
  final String? _alias;
  $FertilizersTable(this.attachedDatabase, [this._alias]);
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
    additionalChecks: GeneratedColumn.checkTextLength(
      minTextLength: 1,
      maxTextLength: 100,
    ),
    type: DriftSqlType.string,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _npkRatioMeta = const VerificationMeta(
    'npkRatio',
  );
  @override
  late final GeneratedColumn<String> npkRatio = GeneratedColumn<String>(
    'npk_ratio',
    aliasedName,
    true,
    type: DriftSqlType.string,
    requiredDuringInsert: false,
  );
  static const VerificationMeta _defaultDilutionMeta = const VerificationMeta(
    'defaultDilution',
  );
  @override
  late final GeneratedColumn<String> defaultDilution = GeneratedColumn<String>(
    'default_dilution',
    aliasedName,
    true,
    type: DriftSqlType.string,
    requiredDuringInsert: false,
  );
  static const VerificationMeta _notesMeta = const VerificationMeta('notes');
  @override
  late final GeneratedColumn<String> notes = GeneratedColumn<String>(
    'notes',
    aliasedName,
    true,
    type: DriftSqlType.string,
    requiredDuringInsert: false,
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
    requiredDuringInsert: false,
    defaultValue: currentDateAndTime,
  );
  @override
  List<GeneratedColumn> get $columns => [
    id,
    name,
    npkRatio,
    defaultDilution,
    notes,
    createdAt,
  ];
  @override
  String get aliasedName => _alias ?? actualTableName;
  @override
  String get actualTableName => $name;
  static const String $name = 'fertilizers';
  @override
  VerificationContext validateIntegrity(
    Insertable<Fertilizer> instance, {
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
    if (data.containsKey('npk_ratio')) {
      context.handle(
        _npkRatioMeta,
        npkRatio.isAcceptableOrUnknown(data['npk_ratio']!, _npkRatioMeta),
      );
    }
    if (data.containsKey('default_dilution')) {
      context.handle(
        _defaultDilutionMeta,
        defaultDilution.isAcceptableOrUnknown(
          data['default_dilution']!,
          _defaultDilutionMeta,
        ),
      );
    }
    if (data.containsKey('notes')) {
      context.handle(
        _notesMeta,
        notes.isAcceptableOrUnknown(data['notes']!, _notesMeta),
      );
    }
    if (data.containsKey('created_at')) {
      context.handle(
        _createdAtMeta,
        createdAt.isAcceptableOrUnknown(data['created_at']!, _createdAtMeta),
      );
    }
    return context;
  }

  @override
  Set<GeneratedColumn> get $primaryKey => {id};
  @override
  Fertilizer map(Map<String, dynamic> data, {String? tablePrefix}) {
    final effectivePrefix = tablePrefix != null ? '$tablePrefix.' : '';
    return Fertilizer(
      id: attachedDatabase.typeMapping.read(
        DriftSqlType.int,
        data['${effectivePrefix}id'],
      )!,
      name: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}name'],
      )!,
      npkRatio: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}npk_ratio'],
      ),
      defaultDilution: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}default_dilution'],
      ),
      notes: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}notes'],
      ),
      createdAt: attachedDatabase.typeMapping.read(
        DriftSqlType.dateTime,
        data['${effectivePrefix}created_at'],
      )!,
    );
  }

  @override
  $FertilizersTable createAlias(String alias) {
    return $FertilizersTable(attachedDatabase, alias);
  }
}

class Fertilizer extends DataClass implements Insertable<Fertilizer> {
  final int id;
  final String name;
  final String? npkRatio;
  final String? defaultDilution;
  final String? notes;
  final DateTime createdAt;
  const Fertilizer({
    required this.id,
    required this.name,
    this.npkRatio,
    this.defaultDilution,
    this.notes,
    required this.createdAt,
  });
  @override
  Map<String, Expression> toColumns(bool nullToAbsent) {
    final map = <String, Expression>{};
    map['id'] = Variable<int>(id);
    map['name'] = Variable<String>(name);
    if (!nullToAbsent || npkRatio != null) {
      map['npk_ratio'] = Variable<String>(npkRatio);
    }
    if (!nullToAbsent || defaultDilution != null) {
      map['default_dilution'] = Variable<String>(defaultDilution);
    }
    if (!nullToAbsent || notes != null) {
      map['notes'] = Variable<String>(notes);
    }
    map['created_at'] = Variable<DateTime>(createdAt);
    return map;
  }

  FertilizersCompanion toCompanion(bool nullToAbsent) {
    return FertilizersCompanion(
      id: Value(id),
      name: Value(name),
      npkRatio: npkRatio == null && nullToAbsent
          ? const Value.absent()
          : Value(npkRatio),
      defaultDilution: defaultDilution == null && nullToAbsent
          ? const Value.absent()
          : Value(defaultDilution),
      notes: notes == null && nullToAbsent
          ? const Value.absent()
          : Value(notes),
      createdAt: Value(createdAt),
    );
  }

  factory Fertilizer.fromJson(
    Map<String, dynamic> json, {
    ValueSerializer? serializer,
  }) {
    serializer ??= driftRuntimeOptions.defaultSerializer;
    return Fertilizer(
      id: serializer.fromJson<int>(json['id']),
      name: serializer.fromJson<String>(json['name']),
      npkRatio: serializer.fromJson<String?>(json['npkRatio']),
      defaultDilution: serializer.fromJson<String?>(json['defaultDilution']),
      notes: serializer.fromJson<String?>(json['notes']),
      createdAt: serializer.fromJson<DateTime>(json['createdAt']),
    );
  }
  @override
  Map<String, dynamic> toJson({ValueSerializer? serializer}) {
    serializer ??= driftRuntimeOptions.defaultSerializer;
    return <String, dynamic>{
      'id': serializer.toJson<int>(id),
      'name': serializer.toJson<String>(name),
      'npkRatio': serializer.toJson<String?>(npkRatio),
      'defaultDilution': serializer.toJson<String?>(defaultDilution),
      'notes': serializer.toJson<String?>(notes),
      'createdAt': serializer.toJson<DateTime>(createdAt),
    };
  }

  Fertilizer copyWith({
    int? id,
    String? name,
    Value<String?> npkRatio = const Value.absent(),
    Value<String?> defaultDilution = const Value.absent(),
    Value<String?> notes = const Value.absent(),
    DateTime? createdAt,
  }) => Fertilizer(
    id: id ?? this.id,
    name: name ?? this.name,
    npkRatio: npkRatio.present ? npkRatio.value : this.npkRatio,
    defaultDilution: defaultDilution.present
        ? defaultDilution.value
        : this.defaultDilution,
    notes: notes.present ? notes.value : this.notes,
    createdAt: createdAt ?? this.createdAt,
  );
  Fertilizer copyWithCompanion(FertilizersCompanion data) {
    return Fertilizer(
      id: data.id.present ? data.id.value : this.id,
      name: data.name.present ? data.name.value : this.name,
      npkRatio: data.npkRatio.present ? data.npkRatio.value : this.npkRatio,
      defaultDilution: data.defaultDilution.present
          ? data.defaultDilution.value
          : this.defaultDilution,
      notes: data.notes.present ? data.notes.value : this.notes,
      createdAt: data.createdAt.present ? data.createdAt.value : this.createdAt,
    );
  }

  @override
  String toString() {
    return (StringBuffer('Fertilizer(')
          ..write('id: $id, ')
          ..write('name: $name, ')
          ..write('npkRatio: $npkRatio, ')
          ..write('defaultDilution: $defaultDilution, ')
          ..write('notes: $notes, ')
          ..write('createdAt: $createdAt')
          ..write(')'))
        .toString();
  }

  @override
  int get hashCode =>
      Object.hash(id, name, npkRatio, defaultDilution, notes, createdAt);
  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      (other is Fertilizer &&
          other.id == this.id &&
          other.name == this.name &&
          other.npkRatio == this.npkRatio &&
          other.defaultDilution == this.defaultDilution &&
          other.notes == this.notes &&
          other.createdAt == this.createdAt);
}

class FertilizersCompanion extends UpdateCompanion<Fertilizer> {
  final Value<int> id;
  final Value<String> name;
  final Value<String?> npkRatio;
  final Value<String?> defaultDilution;
  final Value<String?> notes;
  final Value<DateTime> createdAt;
  const FertilizersCompanion({
    this.id = const Value.absent(),
    this.name = const Value.absent(),
    this.npkRatio = const Value.absent(),
    this.defaultDilution = const Value.absent(),
    this.notes = const Value.absent(),
    this.createdAt = const Value.absent(),
  });
  FertilizersCompanion.insert({
    this.id = const Value.absent(),
    required String name,
    this.npkRatio = const Value.absent(),
    this.defaultDilution = const Value.absent(),
    this.notes = const Value.absent(),
    this.createdAt = const Value.absent(),
  }) : name = Value(name);
  static Insertable<Fertilizer> custom({
    Expression<int>? id,
    Expression<String>? name,
    Expression<String>? npkRatio,
    Expression<String>? defaultDilution,
    Expression<String>? notes,
    Expression<DateTime>? createdAt,
  }) {
    return RawValuesInsertable({
      if (id != null) 'id': id,
      if (name != null) 'name': name,
      if (npkRatio != null) 'npk_ratio': npkRatio,
      if (defaultDilution != null) 'default_dilution': defaultDilution,
      if (notes != null) 'notes': notes,
      if (createdAt != null) 'created_at': createdAt,
    });
  }

  FertilizersCompanion copyWith({
    Value<int>? id,
    Value<String>? name,
    Value<String?>? npkRatio,
    Value<String?>? defaultDilution,
    Value<String?>? notes,
    Value<DateTime>? createdAt,
  }) {
    return FertilizersCompanion(
      id: id ?? this.id,
      name: name ?? this.name,
      npkRatio: npkRatio ?? this.npkRatio,
      defaultDilution: defaultDilution ?? this.defaultDilution,
      notes: notes ?? this.notes,
      createdAt: createdAt ?? this.createdAt,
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
    if (npkRatio.present) {
      map['npk_ratio'] = Variable<String>(npkRatio.value);
    }
    if (defaultDilution.present) {
      map['default_dilution'] = Variable<String>(defaultDilution.value);
    }
    if (notes.present) {
      map['notes'] = Variable<String>(notes.value);
    }
    if (createdAt.present) {
      map['created_at'] = Variable<DateTime>(createdAt.value);
    }
    return map;
  }

  @override
  String toString() {
    return (StringBuffer('FertilizersCompanion(')
          ..write('id: $id, ')
          ..write('name: $name, ')
          ..write('npkRatio: $npkRatio, ')
          ..write('defaultDilution: $defaultDilution, ')
          ..write('notes: $notes, ')
          ..write('createdAt: $createdAt')
          ..write(')'))
        .toString();
  }
}

class $PlantsTable extends Plants with TableInfo<$PlantsTable, Plant> {
  @override
  final GeneratedDatabase attachedDatabase;
  final String? _alias;
  $PlantsTable(this.attachedDatabase, [this._alias]);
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
  static const VerificationMeta _spaceIdMeta = const VerificationMeta(
    'spaceId',
  );
  @override
  late final GeneratedColumn<int> spaceId = GeneratedColumn<int>(
    'space_id',
    aliasedName,
    false,
    type: DriftSqlType.int,
    requiredDuringInsert: true,
    defaultConstraints: GeneratedColumn.constraintIsAlways(
      'REFERENCES spaces (id)',
    ),
  );
  static const VerificationMeta _soilMixIdMeta = const VerificationMeta(
    'soilMixId',
  );
  @override
  late final GeneratedColumn<int> soilMixId = GeneratedColumn<int>(
    'soil_mix_id',
    aliasedName,
    true,
    type: DriftSqlType.int,
    requiredDuringInsert: false,
    defaultConstraints: GeneratedColumn.constraintIsAlways(
      'REFERENCES soil_mixes (id) ON DELETE SET NULL',
    ),
  );
  static const VerificationMeta _nicknameMeta = const VerificationMeta(
    'nickname',
  );
  @override
  late final GeneratedColumn<String> nickname = GeneratedColumn<String>(
    'nickname',
    aliasedName,
    false,
    additionalChecks: GeneratedColumn.checkTextLength(
      minTextLength: 1,
      maxTextLength: 100,
    ),
    type: DriftSqlType.string,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _speciesNameMeta = const VerificationMeta(
    'speciesName',
  );
  @override
  late final GeneratedColumn<String> speciesName = GeneratedColumn<String>(
    'species_name',
    aliasedName,
    false,
    additionalChecks: GeneratedColumn.checkTextLength(
      minTextLength: 1,
      maxTextLength: 120,
    ),
    type: DriftSqlType.string,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _coverPhotoPathMeta = const VerificationMeta(
    'coverPhotoPath',
  );
  @override
  late final GeneratedColumn<String> coverPhotoPath = GeneratedColumn<String>(
    'cover_photo_path',
    aliasedName,
    true,
    type: DriftSqlType.string,
    requiredDuringInsert: false,
  );
  static const VerificationMeta _acquiredAtMeta = const VerificationMeta(
    'acquiredAt',
  );
  @override
  late final GeneratedColumn<DateTime> acquiredAt = GeneratedColumn<DateTime>(
    'acquired_at',
    aliasedName,
    true,
    type: DriftSqlType.dateTime,
    requiredDuringInsert: false,
  );
  @override
  late final GeneratedColumnWithTypeConverter<PotMaterial, String> potMaterial =
      GeneratedColumn<String>(
        'pot_material',
        aliasedName,
        false,
        type: DriftSqlType.string,
        requiredDuringInsert: true,
      ).withConverter<PotMaterial>($PlantsTable.$converterpotMaterial);
  static const VerificationMeta _potSizeInchesMeta = const VerificationMeta(
    'potSizeInches',
  );
  @override
  late final GeneratedColumn<double> potSizeInches = GeneratedColumn<double>(
    'pot_size_inches',
    aliasedName,
    true,
    type: DriftSqlType.double,
    requiredDuringInsert: false,
  );
  static const VerificationMeta _hasDrainageMeta = const VerificationMeta(
    'hasDrainage',
  );
  @override
  late final GeneratedColumn<bool> hasDrainage = GeneratedColumn<bool>(
    'has_drainage',
    aliasedName,
    false,
    type: DriftSqlType.bool,
    requiredDuringInsert: false,
    defaultConstraints: GeneratedColumn.constraintIsAlways(
      'CHECK ("has_drainage" IN (0, 1))',
    ),
    defaultValue: const Constant(true),
  );
  @override
  late final GeneratedColumnWithTypeConverter<WateringMethod, String>
  wateringMethod = GeneratedColumn<String>(
    'watering_method',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: true,
  ).withConverter<WateringMethod>($PlantsTable.$converterwateringMethod);
  static const VerificationMeta _mistingSensitiveMeta = const VerificationMeta(
    'mistingSensitive',
  );
  @override
  late final GeneratedColumn<bool> mistingSensitive = GeneratedColumn<bool>(
    'misting_sensitive',
    aliasedName,
    false,
    type: DriftSqlType.bool,
    requiredDuringInsert: false,
    defaultConstraints: GeneratedColumn.constraintIsAlways(
      'CHECK ("misting_sensitive" IN (0, 1))',
    ),
    defaultValue: const Constant(false),
  );
  static const VerificationMeta _petSafeMeta = const VerificationMeta(
    'petSafe',
  );
  @override
  late final GeneratedColumn<bool> petSafe = GeneratedColumn<bool>(
    'pet_safe',
    aliasedName,
    true,
    type: DriftSqlType.bool,
    requiredDuringInsert: false,
    defaultConstraints: GeneratedColumn.constraintIsAlways(
      'CHECK ("pet_safe" IN (0, 1))',
    ),
  );
  @override
  late final GeneratedColumnWithTypeConverter<PlantStatus, String> status =
      GeneratedColumn<String>(
        'status',
        aliasedName,
        false,
        type: DriftSqlType.string,
        requiredDuringInsert: false,
        clientDefault: () => PlantStatus.thriving.name,
      ).withConverter<PlantStatus>($PlantsTable.$converterstatus);
  static const VerificationMeta _notesMeta = const VerificationMeta('notes');
  @override
  late final GeneratedColumn<String> notes = GeneratedColumn<String>(
    'notes',
    aliasedName,
    true,
    type: DriftSqlType.string,
    requiredDuringInsert: false,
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
    requiredDuringInsert: false,
    defaultValue: currentDateAndTime,
  );
  @override
  List<GeneratedColumn> get $columns => [
    id,
    spaceId,
    soilMixId,
    nickname,
    speciesName,
    coverPhotoPath,
    acquiredAt,
    potMaterial,
    potSizeInches,
    hasDrainage,
    wateringMethod,
    mistingSensitive,
    petSafe,
    status,
    notes,
    createdAt,
  ];
  @override
  String get aliasedName => _alias ?? actualTableName;
  @override
  String get actualTableName => $name;
  static const String $name = 'plants';
  @override
  VerificationContext validateIntegrity(
    Insertable<Plant> instance, {
    bool isInserting = false,
  }) {
    final context = VerificationContext();
    final data = instance.toColumns(true);
    if (data.containsKey('id')) {
      context.handle(_idMeta, id.isAcceptableOrUnknown(data['id']!, _idMeta));
    }
    if (data.containsKey('space_id')) {
      context.handle(
        _spaceIdMeta,
        spaceId.isAcceptableOrUnknown(data['space_id']!, _spaceIdMeta),
      );
    } else if (isInserting) {
      context.missing(_spaceIdMeta);
    }
    if (data.containsKey('soil_mix_id')) {
      context.handle(
        _soilMixIdMeta,
        soilMixId.isAcceptableOrUnknown(data['soil_mix_id']!, _soilMixIdMeta),
      );
    }
    if (data.containsKey('nickname')) {
      context.handle(
        _nicknameMeta,
        nickname.isAcceptableOrUnknown(data['nickname']!, _nicknameMeta),
      );
    } else if (isInserting) {
      context.missing(_nicknameMeta);
    }
    if (data.containsKey('species_name')) {
      context.handle(
        _speciesNameMeta,
        speciesName.isAcceptableOrUnknown(
          data['species_name']!,
          _speciesNameMeta,
        ),
      );
    } else if (isInserting) {
      context.missing(_speciesNameMeta);
    }
    if (data.containsKey('cover_photo_path')) {
      context.handle(
        _coverPhotoPathMeta,
        coverPhotoPath.isAcceptableOrUnknown(
          data['cover_photo_path']!,
          _coverPhotoPathMeta,
        ),
      );
    }
    if (data.containsKey('acquired_at')) {
      context.handle(
        _acquiredAtMeta,
        acquiredAt.isAcceptableOrUnknown(data['acquired_at']!, _acquiredAtMeta),
      );
    }
    if (data.containsKey('pot_size_inches')) {
      context.handle(
        _potSizeInchesMeta,
        potSizeInches.isAcceptableOrUnknown(
          data['pot_size_inches']!,
          _potSizeInchesMeta,
        ),
      );
    }
    if (data.containsKey('has_drainage')) {
      context.handle(
        _hasDrainageMeta,
        hasDrainage.isAcceptableOrUnknown(
          data['has_drainage']!,
          _hasDrainageMeta,
        ),
      );
    }
    if (data.containsKey('misting_sensitive')) {
      context.handle(
        _mistingSensitiveMeta,
        mistingSensitive.isAcceptableOrUnknown(
          data['misting_sensitive']!,
          _mistingSensitiveMeta,
        ),
      );
    }
    if (data.containsKey('pet_safe')) {
      context.handle(
        _petSafeMeta,
        petSafe.isAcceptableOrUnknown(data['pet_safe']!, _petSafeMeta),
      );
    }
    if (data.containsKey('notes')) {
      context.handle(
        _notesMeta,
        notes.isAcceptableOrUnknown(data['notes']!, _notesMeta),
      );
    }
    if (data.containsKey('created_at')) {
      context.handle(
        _createdAtMeta,
        createdAt.isAcceptableOrUnknown(data['created_at']!, _createdAtMeta),
      );
    }
    return context;
  }

  @override
  Set<GeneratedColumn> get $primaryKey => {id};
  @override
  Plant map(Map<String, dynamic> data, {String? tablePrefix}) {
    final effectivePrefix = tablePrefix != null ? '$tablePrefix.' : '';
    return Plant(
      id: attachedDatabase.typeMapping.read(
        DriftSqlType.int,
        data['${effectivePrefix}id'],
      )!,
      spaceId: attachedDatabase.typeMapping.read(
        DriftSqlType.int,
        data['${effectivePrefix}space_id'],
      )!,
      soilMixId: attachedDatabase.typeMapping.read(
        DriftSqlType.int,
        data['${effectivePrefix}soil_mix_id'],
      ),
      nickname: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}nickname'],
      )!,
      speciesName: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}species_name'],
      )!,
      coverPhotoPath: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}cover_photo_path'],
      ),
      acquiredAt: attachedDatabase.typeMapping.read(
        DriftSqlType.dateTime,
        data['${effectivePrefix}acquired_at'],
      ),
      potMaterial: $PlantsTable.$converterpotMaterial.fromSql(
        attachedDatabase.typeMapping.read(
          DriftSqlType.string,
          data['${effectivePrefix}pot_material'],
        )!,
      ),
      potSizeInches: attachedDatabase.typeMapping.read(
        DriftSqlType.double,
        data['${effectivePrefix}pot_size_inches'],
      ),
      hasDrainage: attachedDatabase.typeMapping.read(
        DriftSqlType.bool,
        data['${effectivePrefix}has_drainage'],
      )!,
      wateringMethod: $PlantsTable.$converterwateringMethod.fromSql(
        attachedDatabase.typeMapping.read(
          DriftSqlType.string,
          data['${effectivePrefix}watering_method'],
        )!,
      ),
      mistingSensitive: attachedDatabase.typeMapping.read(
        DriftSqlType.bool,
        data['${effectivePrefix}misting_sensitive'],
      )!,
      petSafe: attachedDatabase.typeMapping.read(
        DriftSqlType.bool,
        data['${effectivePrefix}pet_safe'],
      ),
      status: $PlantsTable.$converterstatus.fromSql(
        attachedDatabase.typeMapping.read(
          DriftSqlType.string,
          data['${effectivePrefix}status'],
        )!,
      ),
      notes: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}notes'],
      ),
      createdAt: attachedDatabase.typeMapping.read(
        DriftSqlType.dateTime,
        data['${effectivePrefix}created_at'],
      )!,
    );
  }

  @override
  $PlantsTable createAlias(String alias) {
    return $PlantsTable(attachedDatabase, alias);
  }

  static JsonTypeConverter2<PotMaterial, String, String> $converterpotMaterial =
      const EnumNameConverter<PotMaterial>(PotMaterial.values);
  static JsonTypeConverter2<WateringMethod, String, String>
  $converterwateringMethod = const EnumNameConverter<WateringMethod>(
    WateringMethod.values,
  );
  static JsonTypeConverter2<PlantStatus, String, String> $converterstatus =
      const EnumNameConverter<PlantStatus>(PlantStatus.values);
}

class Plant extends DataClass implements Insertable<Plant> {
  final int id;
  final int spaceId;
  final int? soilMixId;
  final String nickname;
  final String speciesName;
  final String? coverPhotoPath;
  final DateTime? acquiredAt;
  final PotMaterial potMaterial;
  final double? potSizeInches;
  final bool hasDrainage;
  final WateringMethod wateringMethod;
  final bool mistingSensitive;
  final bool? petSafe;
  final PlantStatus status;
  final String? notes;
  final DateTime createdAt;
  const Plant({
    required this.id,
    required this.spaceId,
    this.soilMixId,
    required this.nickname,
    required this.speciesName,
    this.coverPhotoPath,
    this.acquiredAt,
    required this.potMaterial,
    this.potSizeInches,
    required this.hasDrainage,
    required this.wateringMethod,
    required this.mistingSensitive,
    this.petSafe,
    required this.status,
    this.notes,
    required this.createdAt,
  });
  @override
  Map<String, Expression> toColumns(bool nullToAbsent) {
    final map = <String, Expression>{};
    map['id'] = Variable<int>(id);
    map['space_id'] = Variable<int>(spaceId);
    if (!nullToAbsent || soilMixId != null) {
      map['soil_mix_id'] = Variable<int>(soilMixId);
    }
    map['nickname'] = Variable<String>(nickname);
    map['species_name'] = Variable<String>(speciesName);
    if (!nullToAbsent || coverPhotoPath != null) {
      map['cover_photo_path'] = Variable<String>(coverPhotoPath);
    }
    if (!nullToAbsent || acquiredAt != null) {
      map['acquired_at'] = Variable<DateTime>(acquiredAt);
    }
    {
      map['pot_material'] = Variable<String>(
        $PlantsTable.$converterpotMaterial.toSql(potMaterial),
      );
    }
    if (!nullToAbsent || potSizeInches != null) {
      map['pot_size_inches'] = Variable<double>(potSizeInches);
    }
    map['has_drainage'] = Variable<bool>(hasDrainage);
    {
      map['watering_method'] = Variable<String>(
        $PlantsTable.$converterwateringMethod.toSql(wateringMethod),
      );
    }
    map['misting_sensitive'] = Variable<bool>(mistingSensitive);
    if (!nullToAbsent || petSafe != null) {
      map['pet_safe'] = Variable<bool>(petSafe);
    }
    {
      map['status'] = Variable<String>(
        $PlantsTable.$converterstatus.toSql(status),
      );
    }
    if (!nullToAbsent || notes != null) {
      map['notes'] = Variable<String>(notes);
    }
    map['created_at'] = Variable<DateTime>(createdAt);
    return map;
  }

  PlantsCompanion toCompanion(bool nullToAbsent) {
    return PlantsCompanion(
      id: Value(id),
      spaceId: Value(spaceId),
      soilMixId: soilMixId == null && nullToAbsent
          ? const Value.absent()
          : Value(soilMixId),
      nickname: Value(nickname),
      speciesName: Value(speciesName),
      coverPhotoPath: coverPhotoPath == null && nullToAbsent
          ? const Value.absent()
          : Value(coverPhotoPath),
      acquiredAt: acquiredAt == null && nullToAbsent
          ? const Value.absent()
          : Value(acquiredAt),
      potMaterial: Value(potMaterial),
      potSizeInches: potSizeInches == null && nullToAbsent
          ? const Value.absent()
          : Value(potSizeInches),
      hasDrainage: Value(hasDrainage),
      wateringMethod: Value(wateringMethod),
      mistingSensitive: Value(mistingSensitive),
      petSafe: petSafe == null && nullToAbsent
          ? const Value.absent()
          : Value(petSafe),
      status: Value(status),
      notes: notes == null && nullToAbsent
          ? const Value.absent()
          : Value(notes),
      createdAt: Value(createdAt),
    );
  }

  factory Plant.fromJson(
    Map<String, dynamic> json, {
    ValueSerializer? serializer,
  }) {
    serializer ??= driftRuntimeOptions.defaultSerializer;
    return Plant(
      id: serializer.fromJson<int>(json['id']),
      spaceId: serializer.fromJson<int>(json['spaceId']),
      soilMixId: serializer.fromJson<int?>(json['soilMixId']),
      nickname: serializer.fromJson<String>(json['nickname']),
      speciesName: serializer.fromJson<String>(json['speciesName']),
      coverPhotoPath: serializer.fromJson<String?>(json['coverPhotoPath']),
      acquiredAt: serializer.fromJson<DateTime?>(json['acquiredAt']),
      potMaterial: $PlantsTable.$converterpotMaterial.fromJson(
        serializer.fromJson<String>(json['potMaterial']),
      ),
      potSizeInches: serializer.fromJson<double?>(json['potSizeInches']),
      hasDrainage: serializer.fromJson<bool>(json['hasDrainage']),
      wateringMethod: $PlantsTable.$converterwateringMethod.fromJson(
        serializer.fromJson<String>(json['wateringMethod']),
      ),
      mistingSensitive: serializer.fromJson<bool>(json['mistingSensitive']),
      petSafe: serializer.fromJson<bool?>(json['petSafe']),
      status: $PlantsTable.$converterstatus.fromJson(
        serializer.fromJson<String>(json['status']),
      ),
      notes: serializer.fromJson<String?>(json['notes']),
      createdAt: serializer.fromJson<DateTime>(json['createdAt']),
    );
  }
  @override
  Map<String, dynamic> toJson({ValueSerializer? serializer}) {
    serializer ??= driftRuntimeOptions.defaultSerializer;
    return <String, dynamic>{
      'id': serializer.toJson<int>(id),
      'spaceId': serializer.toJson<int>(spaceId),
      'soilMixId': serializer.toJson<int?>(soilMixId),
      'nickname': serializer.toJson<String>(nickname),
      'speciesName': serializer.toJson<String>(speciesName),
      'coverPhotoPath': serializer.toJson<String?>(coverPhotoPath),
      'acquiredAt': serializer.toJson<DateTime?>(acquiredAt),
      'potMaterial': serializer.toJson<String>(
        $PlantsTable.$converterpotMaterial.toJson(potMaterial),
      ),
      'potSizeInches': serializer.toJson<double?>(potSizeInches),
      'hasDrainage': serializer.toJson<bool>(hasDrainage),
      'wateringMethod': serializer.toJson<String>(
        $PlantsTable.$converterwateringMethod.toJson(wateringMethod),
      ),
      'mistingSensitive': serializer.toJson<bool>(mistingSensitive),
      'petSafe': serializer.toJson<bool?>(petSafe),
      'status': serializer.toJson<String>(
        $PlantsTable.$converterstatus.toJson(status),
      ),
      'notes': serializer.toJson<String?>(notes),
      'createdAt': serializer.toJson<DateTime>(createdAt),
    };
  }

  Plant copyWith({
    int? id,
    int? spaceId,
    Value<int?> soilMixId = const Value.absent(),
    String? nickname,
    String? speciesName,
    Value<String?> coverPhotoPath = const Value.absent(),
    Value<DateTime?> acquiredAt = const Value.absent(),
    PotMaterial? potMaterial,
    Value<double?> potSizeInches = const Value.absent(),
    bool? hasDrainage,
    WateringMethod? wateringMethod,
    bool? mistingSensitive,
    Value<bool?> petSafe = const Value.absent(),
    PlantStatus? status,
    Value<String?> notes = const Value.absent(),
    DateTime? createdAt,
  }) => Plant(
    id: id ?? this.id,
    spaceId: spaceId ?? this.spaceId,
    soilMixId: soilMixId.present ? soilMixId.value : this.soilMixId,
    nickname: nickname ?? this.nickname,
    speciesName: speciesName ?? this.speciesName,
    coverPhotoPath: coverPhotoPath.present
        ? coverPhotoPath.value
        : this.coverPhotoPath,
    acquiredAt: acquiredAt.present ? acquiredAt.value : this.acquiredAt,
    potMaterial: potMaterial ?? this.potMaterial,
    potSizeInches: potSizeInches.present
        ? potSizeInches.value
        : this.potSizeInches,
    hasDrainage: hasDrainage ?? this.hasDrainage,
    wateringMethod: wateringMethod ?? this.wateringMethod,
    mistingSensitive: mistingSensitive ?? this.mistingSensitive,
    petSafe: petSafe.present ? petSafe.value : this.petSafe,
    status: status ?? this.status,
    notes: notes.present ? notes.value : this.notes,
    createdAt: createdAt ?? this.createdAt,
  );
  Plant copyWithCompanion(PlantsCompanion data) {
    return Plant(
      id: data.id.present ? data.id.value : this.id,
      spaceId: data.spaceId.present ? data.spaceId.value : this.spaceId,
      soilMixId: data.soilMixId.present ? data.soilMixId.value : this.soilMixId,
      nickname: data.nickname.present ? data.nickname.value : this.nickname,
      speciesName: data.speciesName.present
          ? data.speciesName.value
          : this.speciesName,
      coverPhotoPath: data.coverPhotoPath.present
          ? data.coverPhotoPath.value
          : this.coverPhotoPath,
      acquiredAt: data.acquiredAt.present
          ? data.acquiredAt.value
          : this.acquiredAt,
      potMaterial: data.potMaterial.present
          ? data.potMaterial.value
          : this.potMaterial,
      potSizeInches: data.potSizeInches.present
          ? data.potSizeInches.value
          : this.potSizeInches,
      hasDrainage: data.hasDrainage.present
          ? data.hasDrainage.value
          : this.hasDrainage,
      wateringMethod: data.wateringMethod.present
          ? data.wateringMethod.value
          : this.wateringMethod,
      mistingSensitive: data.mistingSensitive.present
          ? data.mistingSensitive.value
          : this.mistingSensitive,
      petSafe: data.petSafe.present ? data.petSafe.value : this.petSafe,
      status: data.status.present ? data.status.value : this.status,
      notes: data.notes.present ? data.notes.value : this.notes,
      createdAt: data.createdAt.present ? data.createdAt.value : this.createdAt,
    );
  }

  @override
  String toString() {
    return (StringBuffer('Plant(')
          ..write('id: $id, ')
          ..write('spaceId: $spaceId, ')
          ..write('soilMixId: $soilMixId, ')
          ..write('nickname: $nickname, ')
          ..write('speciesName: $speciesName, ')
          ..write('coverPhotoPath: $coverPhotoPath, ')
          ..write('acquiredAt: $acquiredAt, ')
          ..write('potMaterial: $potMaterial, ')
          ..write('potSizeInches: $potSizeInches, ')
          ..write('hasDrainage: $hasDrainage, ')
          ..write('wateringMethod: $wateringMethod, ')
          ..write('mistingSensitive: $mistingSensitive, ')
          ..write('petSafe: $petSafe, ')
          ..write('status: $status, ')
          ..write('notes: $notes, ')
          ..write('createdAt: $createdAt')
          ..write(')'))
        .toString();
  }

  @override
  int get hashCode => Object.hash(
    id,
    spaceId,
    soilMixId,
    nickname,
    speciesName,
    coverPhotoPath,
    acquiredAt,
    potMaterial,
    potSizeInches,
    hasDrainage,
    wateringMethod,
    mistingSensitive,
    petSafe,
    status,
    notes,
    createdAt,
  );
  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      (other is Plant &&
          other.id == this.id &&
          other.spaceId == this.spaceId &&
          other.soilMixId == this.soilMixId &&
          other.nickname == this.nickname &&
          other.speciesName == this.speciesName &&
          other.coverPhotoPath == this.coverPhotoPath &&
          other.acquiredAt == this.acquiredAt &&
          other.potMaterial == this.potMaterial &&
          other.potSizeInches == this.potSizeInches &&
          other.hasDrainage == this.hasDrainage &&
          other.wateringMethod == this.wateringMethod &&
          other.mistingSensitive == this.mistingSensitive &&
          other.petSafe == this.petSafe &&
          other.status == this.status &&
          other.notes == this.notes &&
          other.createdAt == this.createdAt);
}

class PlantsCompanion extends UpdateCompanion<Plant> {
  final Value<int> id;
  final Value<int> spaceId;
  final Value<int?> soilMixId;
  final Value<String> nickname;
  final Value<String> speciesName;
  final Value<String?> coverPhotoPath;
  final Value<DateTime?> acquiredAt;
  final Value<PotMaterial> potMaterial;
  final Value<double?> potSizeInches;
  final Value<bool> hasDrainage;
  final Value<WateringMethod> wateringMethod;
  final Value<bool> mistingSensitive;
  final Value<bool?> petSafe;
  final Value<PlantStatus> status;
  final Value<String?> notes;
  final Value<DateTime> createdAt;
  const PlantsCompanion({
    this.id = const Value.absent(),
    this.spaceId = const Value.absent(),
    this.soilMixId = const Value.absent(),
    this.nickname = const Value.absent(),
    this.speciesName = const Value.absent(),
    this.coverPhotoPath = const Value.absent(),
    this.acquiredAt = const Value.absent(),
    this.potMaterial = const Value.absent(),
    this.potSizeInches = const Value.absent(),
    this.hasDrainage = const Value.absent(),
    this.wateringMethod = const Value.absent(),
    this.mistingSensitive = const Value.absent(),
    this.petSafe = const Value.absent(),
    this.status = const Value.absent(),
    this.notes = const Value.absent(),
    this.createdAt = const Value.absent(),
  });
  PlantsCompanion.insert({
    this.id = const Value.absent(),
    required int spaceId,
    this.soilMixId = const Value.absent(),
    required String nickname,
    required String speciesName,
    this.coverPhotoPath = const Value.absent(),
    this.acquiredAt = const Value.absent(),
    required PotMaterial potMaterial,
    this.potSizeInches = const Value.absent(),
    this.hasDrainage = const Value.absent(),
    required WateringMethod wateringMethod,
    this.mistingSensitive = const Value.absent(),
    this.petSafe = const Value.absent(),
    this.status = const Value.absent(),
    this.notes = const Value.absent(),
    this.createdAt = const Value.absent(),
  }) : spaceId = Value(spaceId),
       nickname = Value(nickname),
       speciesName = Value(speciesName),
       potMaterial = Value(potMaterial),
       wateringMethod = Value(wateringMethod);
  static Insertable<Plant> custom({
    Expression<int>? id,
    Expression<int>? spaceId,
    Expression<int>? soilMixId,
    Expression<String>? nickname,
    Expression<String>? speciesName,
    Expression<String>? coverPhotoPath,
    Expression<DateTime>? acquiredAt,
    Expression<String>? potMaterial,
    Expression<double>? potSizeInches,
    Expression<bool>? hasDrainage,
    Expression<String>? wateringMethod,
    Expression<bool>? mistingSensitive,
    Expression<bool>? petSafe,
    Expression<String>? status,
    Expression<String>? notes,
    Expression<DateTime>? createdAt,
  }) {
    return RawValuesInsertable({
      if (id != null) 'id': id,
      if (spaceId != null) 'space_id': spaceId,
      if (soilMixId != null) 'soil_mix_id': soilMixId,
      if (nickname != null) 'nickname': nickname,
      if (speciesName != null) 'species_name': speciesName,
      if (coverPhotoPath != null) 'cover_photo_path': coverPhotoPath,
      if (acquiredAt != null) 'acquired_at': acquiredAt,
      if (potMaterial != null) 'pot_material': potMaterial,
      if (potSizeInches != null) 'pot_size_inches': potSizeInches,
      if (hasDrainage != null) 'has_drainage': hasDrainage,
      if (wateringMethod != null) 'watering_method': wateringMethod,
      if (mistingSensitive != null) 'misting_sensitive': mistingSensitive,
      if (petSafe != null) 'pet_safe': petSafe,
      if (status != null) 'status': status,
      if (notes != null) 'notes': notes,
      if (createdAt != null) 'created_at': createdAt,
    });
  }

  PlantsCompanion copyWith({
    Value<int>? id,
    Value<int>? spaceId,
    Value<int?>? soilMixId,
    Value<String>? nickname,
    Value<String>? speciesName,
    Value<String?>? coverPhotoPath,
    Value<DateTime?>? acquiredAt,
    Value<PotMaterial>? potMaterial,
    Value<double?>? potSizeInches,
    Value<bool>? hasDrainage,
    Value<WateringMethod>? wateringMethod,
    Value<bool>? mistingSensitive,
    Value<bool?>? petSafe,
    Value<PlantStatus>? status,
    Value<String?>? notes,
    Value<DateTime>? createdAt,
  }) {
    return PlantsCompanion(
      id: id ?? this.id,
      spaceId: spaceId ?? this.spaceId,
      soilMixId: soilMixId ?? this.soilMixId,
      nickname: nickname ?? this.nickname,
      speciesName: speciesName ?? this.speciesName,
      coverPhotoPath: coverPhotoPath ?? this.coverPhotoPath,
      acquiredAt: acquiredAt ?? this.acquiredAt,
      potMaterial: potMaterial ?? this.potMaterial,
      potSizeInches: potSizeInches ?? this.potSizeInches,
      hasDrainage: hasDrainage ?? this.hasDrainage,
      wateringMethod: wateringMethod ?? this.wateringMethod,
      mistingSensitive: mistingSensitive ?? this.mistingSensitive,
      petSafe: petSafe ?? this.petSafe,
      status: status ?? this.status,
      notes: notes ?? this.notes,
      createdAt: createdAt ?? this.createdAt,
    );
  }

  @override
  Map<String, Expression> toColumns(bool nullToAbsent) {
    final map = <String, Expression>{};
    if (id.present) {
      map['id'] = Variable<int>(id.value);
    }
    if (spaceId.present) {
      map['space_id'] = Variable<int>(spaceId.value);
    }
    if (soilMixId.present) {
      map['soil_mix_id'] = Variable<int>(soilMixId.value);
    }
    if (nickname.present) {
      map['nickname'] = Variable<String>(nickname.value);
    }
    if (speciesName.present) {
      map['species_name'] = Variable<String>(speciesName.value);
    }
    if (coverPhotoPath.present) {
      map['cover_photo_path'] = Variable<String>(coverPhotoPath.value);
    }
    if (acquiredAt.present) {
      map['acquired_at'] = Variable<DateTime>(acquiredAt.value);
    }
    if (potMaterial.present) {
      map['pot_material'] = Variable<String>(
        $PlantsTable.$converterpotMaterial.toSql(potMaterial.value),
      );
    }
    if (potSizeInches.present) {
      map['pot_size_inches'] = Variable<double>(potSizeInches.value);
    }
    if (hasDrainage.present) {
      map['has_drainage'] = Variable<bool>(hasDrainage.value);
    }
    if (wateringMethod.present) {
      map['watering_method'] = Variable<String>(
        $PlantsTable.$converterwateringMethod.toSql(wateringMethod.value),
      );
    }
    if (mistingSensitive.present) {
      map['misting_sensitive'] = Variable<bool>(mistingSensitive.value);
    }
    if (petSafe.present) {
      map['pet_safe'] = Variable<bool>(petSafe.value);
    }
    if (status.present) {
      map['status'] = Variable<String>(
        $PlantsTable.$converterstatus.toSql(status.value),
      );
    }
    if (notes.present) {
      map['notes'] = Variable<String>(notes.value);
    }
    if (createdAt.present) {
      map['created_at'] = Variable<DateTime>(createdAt.value);
    }
    return map;
  }

  @override
  String toString() {
    return (StringBuffer('PlantsCompanion(')
          ..write('id: $id, ')
          ..write('spaceId: $spaceId, ')
          ..write('soilMixId: $soilMixId, ')
          ..write('nickname: $nickname, ')
          ..write('speciesName: $speciesName, ')
          ..write('coverPhotoPath: $coverPhotoPath, ')
          ..write('acquiredAt: $acquiredAt, ')
          ..write('potMaterial: $potMaterial, ')
          ..write('potSizeInches: $potSizeInches, ')
          ..write('hasDrainage: $hasDrainage, ')
          ..write('wateringMethod: $wateringMethod, ')
          ..write('mistingSensitive: $mistingSensitive, ')
          ..write('petSafe: $petSafe, ')
          ..write('status: $status, ')
          ..write('notes: $notes, ')
          ..write('createdAt: $createdAt')
          ..write(')'))
        .toString();
  }
}

class $CareSchedulesTable extends CareSchedules
    with TableInfo<$CareSchedulesTable, CareSchedule> {
  @override
  final GeneratedDatabase attachedDatabase;
  final String? _alias;
  $CareSchedulesTable(this.attachedDatabase, [this._alias]);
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
  static const VerificationMeta _plantIdMeta = const VerificationMeta(
    'plantId',
  );
  @override
  late final GeneratedColumn<int> plantId = GeneratedColumn<int>(
    'plant_id',
    aliasedName,
    false,
    type: DriftSqlType.int,
    requiredDuringInsert: true,
    defaultConstraints: GeneratedColumn.constraintIsAlways(
      'REFERENCES plants (id) ON DELETE CASCADE',
    ),
  );
  @override
  late final GeneratedColumnWithTypeConverter<CareTaskType, String> taskType =
      GeneratedColumn<String>(
        'task_type',
        aliasedName,
        false,
        type: DriftSqlType.string,
        requiredDuringInsert: true,
      ).withConverter<CareTaskType>($CareSchedulesTable.$convertertaskType);
  static const VerificationMeta _intervalDaysMeta = const VerificationMeta(
    'intervalDays',
  );
  @override
  late final GeneratedColumn<int> intervalDays = GeneratedColumn<int>(
    'interval_days',
    aliasedName,
    false,
    type: DriftSqlType.int,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _adaptiveEnabledMeta = const VerificationMeta(
    'adaptiveEnabled',
  );
  @override
  late final GeneratedColumn<bool> adaptiveEnabled = GeneratedColumn<bool>(
    'adaptive_enabled',
    aliasedName,
    false,
    type: DriftSqlType.bool,
    requiredDuringInsert: false,
    defaultConstraints: GeneratedColumn.constraintIsAlways(
      'CHECK ("adaptive_enabled" IN (0, 1))',
    ),
    defaultValue: const Constant(true),
  );
  static const VerificationMeta _nextDueAtMeta = const VerificationMeta(
    'nextDueAt',
  );
  @override
  late final GeneratedColumn<DateTime> nextDueAt = GeneratedColumn<DateTime>(
    'next_due_at',
    aliasedName,
    false,
    type: DriftSqlType.dateTime,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _lastCompletedAtMeta = const VerificationMeta(
    'lastCompletedAt',
  );
  @override
  late final GeneratedColumn<DateTime> lastCompletedAt =
      GeneratedColumn<DateTime>(
        'last_completed_at',
        aliasedName,
        true,
        type: DriftSqlType.dateTime,
        requiredDuringInsert: false,
      );
  static const VerificationMeta _snoozeCountCurrentCycleMeta =
      const VerificationMeta('snoozeCountCurrentCycle');
  @override
  late final GeneratedColumn<int> snoozeCountCurrentCycle =
      GeneratedColumn<int>(
        'snooze_count_current_cycle',
        aliasedName,
        false,
        type: DriftSqlType.int,
        requiredDuringInsert: false,
        defaultValue: const Constant(0),
      );
  static const VerificationMeta _consecutiveSnoozeCyclesMeta =
      const VerificationMeta('consecutiveSnoozeCycles');
  @override
  late final GeneratedColumn<int> consecutiveSnoozeCycles =
      GeneratedColumn<int>(
        'consecutive_snooze_cycles',
        aliasedName,
        false,
        type: DriftSqlType.int,
        requiredDuringInsert: false,
        defaultValue: const Constant(0),
      );
  static const VerificationMeta _fertilizerIdMeta = const VerificationMeta(
    'fertilizerId',
  );
  @override
  late final GeneratedColumn<int> fertilizerId = GeneratedColumn<int>(
    'fertilizer_id',
    aliasedName,
    true,
    type: DriftSqlType.int,
    requiredDuringInsert: false,
    defaultConstraints: GeneratedColumn.constraintIsAlways(
      'REFERENCES fertilizers (id) ON DELETE SET NULL',
    ),
  );
  static const VerificationMeta _customNoteMeta = const VerificationMeta(
    'customNote',
  );
  @override
  late final GeneratedColumn<String> customNote = GeneratedColumn<String>(
    'custom_note',
    aliasedName,
    true,
    type: DriftSqlType.string,
    requiredDuringInsert: false,
  );
  static const VerificationMeta _isActiveMeta = const VerificationMeta(
    'isActive',
  );
  @override
  late final GeneratedColumn<bool> isActive = GeneratedColumn<bool>(
    'is_active',
    aliasedName,
    false,
    type: DriftSqlType.bool,
    requiredDuringInsert: false,
    defaultConstraints: GeneratedColumn.constraintIsAlways(
      'CHECK ("is_active" IN (0, 1))',
    ),
    defaultValue: const Constant(true),
  );
  @override
  List<GeneratedColumn> get $columns => [
    id,
    plantId,
    taskType,
    intervalDays,
    adaptiveEnabled,
    nextDueAt,
    lastCompletedAt,
    snoozeCountCurrentCycle,
    consecutiveSnoozeCycles,
    fertilizerId,
    customNote,
    isActive,
  ];
  @override
  String get aliasedName => _alias ?? actualTableName;
  @override
  String get actualTableName => $name;
  static const String $name = 'care_schedules';
  @override
  VerificationContext validateIntegrity(
    Insertable<CareSchedule> instance, {
    bool isInserting = false,
  }) {
    final context = VerificationContext();
    final data = instance.toColumns(true);
    if (data.containsKey('id')) {
      context.handle(_idMeta, id.isAcceptableOrUnknown(data['id']!, _idMeta));
    }
    if (data.containsKey('plant_id')) {
      context.handle(
        _plantIdMeta,
        plantId.isAcceptableOrUnknown(data['plant_id']!, _plantIdMeta),
      );
    } else if (isInserting) {
      context.missing(_plantIdMeta);
    }
    if (data.containsKey('interval_days')) {
      context.handle(
        _intervalDaysMeta,
        intervalDays.isAcceptableOrUnknown(
          data['interval_days']!,
          _intervalDaysMeta,
        ),
      );
    } else if (isInserting) {
      context.missing(_intervalDaysMeta);
    }
    if (data.containsKey('adaptive_enabled')) {
      context.handle(
        _adaptiveEnabledMeta,
        adaptiveEnabled.isAcceptableOrUnknown(
          data['adaptive_enabled']!,
          _adaptiveEnabledMeta,
        ),
      );
    }
    if (data.containsKey('next_due_at')) {
      context.handle(
        _nextDueAtMeta,
        nextDueAt.isAcceptableOrUnknown(data['next_due_at']!, _nextDueAtMeta),
      );
    } else if (isInserting) {
      context.missing(_nextDueAtMeta);
    }
    if (data.containsKey('last_completed_at')) {
      context.handle(
        _lastCompletedAtMeta,
        lastCompletedAt.isAcceptableOrUnknown(
          data['last_completed_at']!,
          _lastCompletedAtMeta,
        ),
      );
    }
    if (data.containsKey('snooze_count_current_cycle')) {
      context.handle(
        _snoozeCountCurrentCycleMeta,
        snoozeCountCurrentCycle.isAcceptableOrUnknown(
          data['snooze_count_current_cycle']!,
          _snoozeCountCurrentCycleMeta,
        ),
      );
    }
    if (data.containsKey('consecutive_snooze_cycles')) {
      context.handle(
        _consecutiveSnoozeCyclesMeta,
        consecutiveSnoozeCycles.isAcceptableOrUnknown(
          data['consecutive_snooze_cycles']!,
          _consecutiveSnoozeCyclesMeta,
        ),
      );
    }
    if (data.containsKey('fertilizer_id')) {
      context.handle(
        _fertilizerIdMeta,
        fertilizerId.isAcceptableOrUnknown(
          data['fertilizer_id']!,
          _fertilizerIdMeta,
        ),
      );
    }
    if (data.containsKey('custom_note')) {
      context.handle(
        _customNoteMeta,
        customNote.isAcceptableOrUnknown(data['custom_note']!, _customNoteMeta),
      );
    }
    if (data.containsKey('is_active')) {
      context.handle(
        _isActiveMeta,
        isActive.isAcceptableOrUnknown(data['is_active']!, _isActiveMeta),
      );
    }
    return context;
  }

  @override
  Set<GeneratedColumn> get $primaryKey => {id};
  @override
  CareSchedule map(Map<String, dynamic> data, {String? tablePrefix}) {
    final effectivePrefix = tablePrefix != null ? '$tablePrefix.' : '';
    return CareSchedule(
      id: attachedDatabase.typeMapping.read(
        DriftSqlType.int,
        data['${effectivePrefix}id'],
      )!,
      plantId: attachedDatabase.typeMapping.read(
        DriftSqlType.int,
        data['${effectivePrefix}plant_id'],
      )!,
      taskType: $CareSchedulesTable.$convertertaskType.fromSql(
        attachedDatabase.typeMapping.read(
          DriftSqlType.string,
          data['${effectivePrefix}task_type'],
        )!,
      ),
      intervalDays: attachedDatabase.typeMapping.read(
        DriftSqlType.int,
        data['${effectivePrefix}interval_days'],
      )!,
      adaptiveEnabled: attachedDatabase.typeMapping.read(
        DriftSqlType.bool,
        data['${effectivePrefix}adaptive_enabled'],
      )!,
      nextDueAt: attachedDatabase.typeMapping.read(
        DriftSqlType.dateTime,
        data['${effectivePrefix}next_due_at'],
      )!,
      lastCompletedAt: attachedDatabase.typeMapping.read(
        DriftSqlType.dateTime,
        data['${effectivePrefix}last_completed_at'],
      ),
      snoozeCountCurrentCycle: attachedDatabase.typeMapping.read(
        DriftSqlType.int,
        data['${effectivePrefix}snooze_count_current_cycle'],
      )!,
      consecutiveSnoozeCycles: attachedDatabase.typeMapping.read(
        DriftSqlType.int,
        data['${effectivePrefix}consecutive_snooze_cycles'],
      )!,
      fertilizerId: attachedDatabase.typeMapping.read(
        DriftSqlType.int,
        data['${effectivePrefix}fertilizer_id'],
      ),
      customNote: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}custom_note'],
      ),
      isActive: attachedDatabase.typeMapping.read(
        DriftSqlType.bool,
        data['${effectivePrefix}is_active'],
      )!,
    );
  }

  @override
  $CareSchedulesTable createAlias(String alias) {
    return $CareSchedulesTable(attachedDatabase, alias);
  }

  static JsonTypeConverter2<CareTaskType, String, String> $convertertaskType =
      const EnumNameConverter<CareTaskType>(CareTaskType.values);
}

class CareSchedule extends DataClass implements Insertable<CareSchedule> {
  final int id;
  final int plantId;
  final CareTaskType taskType;
  final int intervalDays;
  final bool adaptiveEnabled;
  final DateTime nextDueAt;
  final DateTime? lastCompletedAt;
  final int snoozeCountCurrentCycle;
  final int consecutiveSnoozeCycles;
  final int? fertilizerId;
  final String? customNote;
  final bool isActive;
  const CareSchedule({
    required this.id,
    required this.plantId,
    required this.taskType,
    required this.intervalDays,
    required this.adaptiveEnabled,
    required this.nextDueAt,
    this.lastCompletedAt,
    required this.snoozeCountCurrentCycle,
    required this.consecutiveSnoozeCycles,
    this.fertilizerId,
    this.customNote,
    required this.isActive,
  });
  @override
  Map<String, Expression> toColumns(bool nullToAbsent) {
    final map = <String, Expression>{};
    map['id'] = Variable<int>(id);
    map['plant_id'] = Variable<int>(plantId);
    {
      map['task_type'] = Variable<String>(
        $CareSchedulesTable.$convertertaskType.toSql(taskType),
      );
    }
    map['interval_days'] = Variable<int>(intervalDays);
    map['adaptive_enabled'] = Variable<bool>(adaptiveEnabled);
    map['next_due_at'] = Variable<DateTime>(nextDueAt);
    if (!nullToAbsent || lastCompletedAt != null) {
      map['last_completed_at'] = Variable<DateTime>(lastCompletedAt);
    }
    map['snooze_count_current_cycle'] = Variable<int>(snoozeCountCurrentCycle);
    map['consecutive_snooze_cycles'] = Variable<int>(consecutiveSnoozeCycles);
    if (!nullToAbsent || fertilizerId != null) {
      map['fertilizer_id'] = Variable<int>(fertilizerId);
    }
    if (!nullToAbsent || customNote != null) {
      map['custom_note'] = Variable<String>(customNote);
    }
    map['is_active'] = Variable<bool>(isActive);
    return map;
  }

  CareSchedulesCompanion toCompanion(bool nullToAbsent) {
    return CareSchedulesCompanion(
      id: Value(id),
      plantId: Value(plantId),
      taskType: Value(taskType),
      intervalDays: Value(intervalDays),
      adaptiveEnabled: Value(adaptiveEnabled),
      nextDueAt: Value(nextDueAt),
      lastCompletedAt: lastCompletedAt == null && nullToAbsent
          ? const Value.absent()
          : Value(lastCompletedAt),
      snoozeCountCurrentCycle: Value(snoozeCountCurrentCycle),
      consecutiveSnoozeCycles: Value(consecutiveSnoozeCycles),
      fertilizerId: fertilizerId == null && nullToAbsent
          ? const Value.absent()
          : Value(fertilizerId),
      customNote: customNote == null && nullToAbsent
          ? const Value.absent()
          : Value(customNote),
      isActive: Value(isActive),
    );
  }

  factory CareSchedule.fromJson(
    Map<String, dynamic> json, {
    ValueSerializer? serializer,
  }) {
    serializer ??= driftRuntimeOptions.defaultSerializer;
    return CareSchedule(
      id: serializer.fromJson<int>(json['id']),
      plantId: serializer.fromJson<int>(json['plantId']),
      taskType: $CareSchedulesTable.$convertertaskType.fromJson(
        serializer.fromJson<String>(json['taskType']),
      ),
      intervalDays: serializer.fromJson<int>(json['intervalDays']),
      adaptiveEnabled: serializer.fromJson<bool>(json['adaptiveEnabled']),
      nextDueAt: serializer.fromJson<DateTime>(json['nextDueAt']),
      lastCompletedAt: serializer.fromJson<DateTime?>(json['lastCompletedAt']),
      snoozeCountCurrentCycle: serializer.fromJson<int>(
        json['snoozeCountCurrentCycle'],
      ),
      consecutiveSnoozeCycles: serializer.fromJson<int>(
        json['consecutiveSnoozeCycles'],
      ),
      fertilizerId: serializer.fromJson<int?>(json['fertilizerId']),
      customNote: serializer.fromJson<String?>(json['customNote']),
      isActive: serializer.fromJson<bool>(json['isActive']),
    );
  }
  @override
  Map<String, dynamic> toJson({ValueSerializer? serializer}) {
    serializer ??= driftRuntimeOptions.defaultSerializer;
    return <String, dynamic>{
      'id': serializer.toJson<int>(id),
      'plantId': serializer.toJson<int>(plantId),
      'taskType': serializer.toJson<String>(
        $CareSchedulesTable.$convertertaskType.toJson(taskType),
      ),
      'intervalDays': serializer.toJson<int>(intervalDays),
      'adaptiveEnabled': serializer.toJson<bool>(adaptiveEnabled),
      'nextDueAt': serializer.toJson<DateTime>(nextDueAt),
      'lastCompletedAt': serializer.toJson<DateTime?>(lastCompletedAt),
      'snoozeCountCurrentCycle': serializer.toJson<int>(
        snoozeCountCurrentCycle,
      ),
      'consecutiveSnoozeCycles': serializer.toJson<int>(
        consecutiveSnoozeCycles,
      ),
      'fertilizerId': serializer.toJson<int?>(fertilizerId),
      'customNote': serializer.toJson<String?>(customNote),
      'isActive': serializer.toJson<bool>(isActive),
    };
  }

  CareSchedule copyWith({
    int? id,
    int? plantId,
    CareTaskType? taskType,
    int? intervalDays,
    bool? adaptiveEnabled,
    DateTime? nextDueAt,
    Value<DateTime?> lastCompletedAt = const Value.absent(),
    int? snoozeCountCurrentCycle,
    int? consecutiveSnoozeCycles,
    Value<int?> fertilizerId = const Value.absent(),
    Value<String?> customNote = const Value.absent(),
    bool? isActive,
  }) => CareSchedule(
    id: id ?? this.id,
    plantId: plantId ?? this.plantId,
    taskType: taskType ?? this.taskType,
    intervalDays: intervalDays ?? this.intervalDays,
    adaptiveEnabled: adaptiveEnabled ?? this.adaptiveEnabled,
    nextDueAt: nextDueAt ?? this.nextDueAt,
    lastCompletedAt: lastCompletedAt.present
        ? lastCompletedAt.value
        : this.lastCompletedAt,
    snoozeCountCurrentCycle:
        snoozeCountCurrentCycle ?? this.snoozeCountCurrentCycle,
    consecutiveSnoozeCycles:
        consecutiveSnoozeCycles ?? this.consecutiveSnoozeCycles,
    fertilizerId: fertilizerId.present ? fertilizerId.value : this.fertilizerId,
    customNote: customNote.present ? customNote.value : this.customNote,
    isActive: isActive ?? this.isActive,
  );
  CareSchedule copyWithCompanion(CareSchedulesCompanion data) {
    return CareSchedule(
      id: data.id.present ? data.id.value : this.id,
      plantId: data.plantId.present ? data.plantId.value : this.plantId,
      taskType: data.taskType.present ? data.taskType.value : this.taskType,
      intervalDays: data.intervalDays.present
          ? data.intervalDays.value
          : this.intervalDays,
      adaptiveEnabled: data.adaptiveEnabled.present
          ? data.adaptiveEnabled.value
          : this.adaptiveEnabled,
      nextDueAt: data.nextDueAt.present ? data.nextDueAt.value : this.nextDueAt,
      lastCompletedAt: data.lastCompletedAt.present
          ? data.lastCompletedAt.value
          : this.lastCompletedAt,
      snoozeCountCurrentCycle: data.snoozeCountCurrentCycle.present
          ? data.snoozeCountCurrentCycle.value
          : this.snoozeCountCurrentCycle,
      consecutiveSnoozeCycles: data.consecutiveSnoozeCycles.present
          ? data.consecutiveSnoozeCycles.value
          : this.consecutiveSnoozeCycles,
      fertilizerId: data.fertilizerId.present
          ? data.fertilizerId.value
          : this.fertilizerId,
      customNote: data.customNote.present
          ? data.customNote.value
          : this.customNote,
      isActive: data.isActive.present ? data.isActive.value : this.isActive,
    );
  }

  @override
  String toString() {
    return (StringBuffer('CareSchedule(')
          ..write('id: $id, ')
          ..write('plantId: $plantId, ')
          ..write('taskType: $taskType, ')
          ..write('intervalDays: $intervalDays, ')
          ..write('adaptiveEnabled: $adaptiveEnabled, ')
          ..write('nextDueAt: $nextDueAt, ')
          ..write('lastCompletedAt: $lastCompletedAt, ')
          ..write('snoozeCountCurrentCycle: $snoozeCountCurrentCycle, ')
          ..write('consecutiveSnoozeCycles: $consecutiveSnoozeCycles, ')
          ..write('fertilizerId: $fertilizerId, ')
          ..write('customNote: $customNote, ')
          ..write('isActive: $isActive')
          ..write(')'))
        .toString();
  }

  @override
  int get hashCode => Object.hash(
    id,
    plantId,
    taskType,
    intervalDays,
    adaptiveEnabled,
    nextDueAt,
    lastCompletedAt,
    snoozeCountCurrentCycle,
    consecutiveSnoozeCycles,
    fertilizerId,
    customNote,
    isActive,
  );
  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      (other is CareSchedule &&
          other.id == this.id &&
          other.plantId == this.plantId &&
          other.taskType == this.taskType &&
          other.intervalDays == this.intervalDays &&
          other.adaptiveEnabled == this.adaptiveEnabled &&
          other.nextDueAt == this.nextDueAt &&
          other.lastCompletedAt == this.lastCompletedAt &&
          other.snoozeCountCurrentCycle == this.snoozeCountCurrentCycle &&
          other.consecutiveSnoozeCycles == this.consecutiveSnoozeCycles &&
          other.fertilizerId == this.fertilizerId &&
          other.customNote == this.customNote &&
          other.isActive == this.isActive);
}

class CareSchedulesCompanion extends UpdateCompanion<CareSchedule> {
  final Value<int> id;
  final Value<int> plantId;
  final Value<CareTaskType> taskType;
  final Value<int> intervalDays;
  final Value<bool> adaptiveEnabled;
  final Value<DateTime> nextDueAt;
  final Value<DateTime?> lastCompletedAt;
  final Value<int> snoozeCountCurrentCycle;
  final Value<int> consecutiveSnoozeCycles;
  final Value<int?> fertilizerId;
  final Value<String?> customNote;
  final Value<bool> isActive;
  const CareSchedulesCompanion({
    this.id = const Value.absent(),
    this.plantId = const Value.absent(),
    this.taskType = const Value.absent(),
    this.intervalDays = const Value.absent(),
    this.adaptiveEnabled = const Value.absent(),
    this.nextDueAt = const Value.absent(),
    this.lastCompletedAt = const Value.absent(),
    this.snoozeCountCurrentCycle = const Value.absent(),
    this.consecutiveSnoozeCycles = const Value.absent(),
    this.fertilizerId = const Value.absent(),
    this.customNote = const Value.absent(),
    this.isActive = const Value.absent(),
  });
  CareSchedulesCompanion.insert({
    this.id = const Value.absent(),
    required int plantId,
    required CareTaskType taskType,
    required int intervalDays,
    this.adaptiveEnabled = const Value.absent(),
    required DateTime nextDueAt,
    this.lastCompletedAt = const Value.absent(),
    this.snoozeCountCurrentCycle = const Value.absent(),
    this.consecutiveSnoozeCycles = const Value.absent(),
    this.fertilizerId = const Value.absent(),
    this.customNote = const Value.absent(),
    this.isActive = const Value.absent(),
  }) : plantId = Value(plantId),
       taskType = Value(taskType),
       intervalDays = Value(intervalDays),
       nextDueAt = Value(nextDueAt);
  static Insertable<CareSchedule> custom({
    Expression<int>? id,
    Expression<int>? plantId,
    Expression<String>? taskType,
    Expression<int>? intervalDays,
    Expression<bool>? adaptiveEnabled,
    Expression<DateTime>? nextDueAt,
    Expression<DateTime>? lastCompletedAt,
    Expression<int>? snoozeCountCurrentCycle,
    Expression<int>? consecutiveSnoozeCycles,
    Expression<int>? fertilizerId,
    Expression<String>? customNote,
    Expression<bool>? isActive,
  }) {
    return RawValuesInsertable({
      if (id != null) 'id': id,
      if (plantId != null) 'plant_id': plantId,
      if (taskType != null) 'task_type': taskType,
      if (intervalDays != null) 'interval_days': intervalDays,
      if (adaptiveEnabled != null) 'adaptive_enabled': adaptiveEnabled,
      if (nextDueAt != null) 'next_due_at': nextDueAt,
      if (lastCompletedAt != null) 'last_completed_at': lastCompletedAt,
      if (snoozeCountCurrentCycle != null)
        'snooze_count_current_cycle': snoozeCountCurrentCycle,
      if (consecutiveSnoozeCycles != null)
        'consecutive_snooze_cycles': consecutiveSnoozeCycles,
      if (fertilizerId != null) 'fertilizer_id': fertilizerId,
      if (customNote != null) 'custom_note': customNote,
      if (isActive != null) 'is_active': isActive,
    });
  }

  CareSchedulesCompanion copyWith({
    Value<int>? id,
    Value<int>? plantId,
    Value<CareTaskType>? taskType,
    Value<int>? intervalDays,
    Value<bool>? adaptiveEnabled,
    Value<DateTime>? nextDueAt,
    Value<DateTime?>? lastCompletedAt,
    Value<int>? snoozeCountCurrentCycle,
    Value<int>? consecutiveSnoozeCycles,
    Value<int?>? fertilizerId,
    Value<String?>? customNote,
    Value<bool>? isActive,
  }) {
    return CareSchedulesCompanion(
      id: id ?? this.id,
      plantId: plantId ?? this.plantId,
      taskType: taskType ?? this.taskType,
      intervalDays: intervalDays ?? this.intervalDays,
      adaptiveEnabled: adaptiveEnabled ?? this.adaptiveEnabled,
      nextDueAt: nextDueAt ?? this.nextDueAt,
      lastCompletedAt: lastCompletedAt ?? this.lastCompletedAt,
      snoozeCountCurrentCycle:
          snoozeCountCurrentCycle ?? this.snoozeCountCurrentCycle,
      consecutiveSnoozeCycles:
          consecutiveSnoozeCycles ?? this.consecutiveSnoozeCycles,
      fertilizerId: fertilizerId ?? this.fertilizerId,
      customNote: customNote ?? this.customNote,
      isActive: isActive ?? this.isActive,
    );
  }

  @override
  Map<String, Expression> toColumns(bool nullToAbsent) {
    final map = <String, Expression>{};
    if (id.present) {
      map['id'] = Variable<int>(id.value);
    }
    if (plantId.present) {
      map['plant_id'] = Variable<int>(plantId.value);
    }
    if (taskType.present) {
      map['task_type'] = Variable<String>(
        $CareSchedulesTable.$convertertaskType.toSql(taskType.value),
      );
    }
    if (intervalDays.present) {
      map['interval_days'] = Variable<int>(intervalDays.value);
    }
    if (adaptiveEnabled.present) {
      map['adaptive_enabled'] = Variable<bool>(adaptiveEnabled.value);
    }
    if (nextDueAt.present) {
      map['next_due_at'] = Variable<DateTime>(nextDueAt.value);
    }
    if (lastCompletedAt.present) {
      map['last_completed_at'] = Variable<DateTime>(lastCompletedAt.value);
    }
    if (snoozeCountCurrentCycle.present) {
      map['snooze_count_current_cycle'] = Variable<int>(
        snoozeCountCurrentCycle.value,
      );
    }
    if (consecutiveSnoozeCycles.present) {
      map['consecutive_snooze_cycles'] = Variable<int>(
        consecutiveSnoozeCycles.value,
      );
    }
    if (fertilizerId.present) {
      map['fertilizer_id'] = Variable<int>(fertilizerId.value);
    }
    if (customNote.present) {
      map['custom_note'] = Variable<String>(customNote.value);
    }
    if (isActive.present) {
      map['is_active'] = Variable<bool>(isActive.value);
    }
    return map;
  }

  @override
  String toString() {
    return (StringBuffer('CareSchedulesCompanion(')
          ..write('id: $id, ')
          ..write('plantId: $plantId, ')
          ..write('taskType: $taskType, ')
          ..write('intervalDays: $intervalDays, ')
          ..write('adaptiveEnabled: $adaptiveEnabled, ')
          ..write('nextDueAt: $nextDueAt, ')
          ..write('lastCompletedAt: $lastCompletedAt, ')
          ..write('snoozeCountCurrentCycle: $snoozeCountCurrentCycle, ')
          ..write('consecutiveSnoozeCycles: $consecutiveSnoozeCycles, ')
          ..write('fertilizerId: $fertilizerId, ')
          ..write('customNote: $customNote, ')
          ..write('isActive: $isActive')
          ..write(')'))
        .toString();
  }
}

class $CareLogsTable extends CareLogs with TableInfo<$CareLogsTable, CareLog> {
  @override
  final GeneratedDatabase attachedDatabase;
  final String? _alias;
  $CareLogsTable(this.attachedDatabase, [this._alias]);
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
  static const VerificationMeta _plantIdMeta = const VerificationMeta(
    'plantId',
  );
  @override
  late final GeneratedColumn<int> plantId = GeneratedColumn<int>(
    'plant_id',
    aliasedName,
    false,
    type: DriftSqlType.int,
    requiredDuringInsert: true,
    defaultConstraints: GeneratedColumn.constraintIsAlways(
      'REFERENCES plants (id) ON DELETE CASCADE',
    ),
  );
  static const VerificationMeta _scheduleIdMeta = const VerificationMeta(
    'scheduleId',
  );
  @override
  late final GeneratedColumn<int> scheduleId = GeneratedColumn<int>(
    'schedule_id',
    aliasedName,
    true,
    type: DriftSqlType.int,
    requiredDuringInsert: false,
    defaultConstraints: GeneratedColumn.constraintIsAlways(
      'REFERENCES care_schedules (id) ON DELETE SET NULL',
    ),
  );
  @override
  late final GeneratedColumnWithTypeConverter<CareTaskType, String> taskType =
      GeneratedColumn<String>(
        'task_type',
        aliasedName,
        false,
        type: DriftSqlType.string,
        requiredDuringInsert: true,
      ).withConverter<CareTaskType>($CareLogsTable.$convertertaskType);
  @override
  late final GeneratedColumnWithTypeConverter<CareLogAction, String> action =
      GeneratedColumn<String>(
        'action',
        aliasedName,
        false,
        type: DriftSqlType.string,
        requiredDuringInsert: true,
      ).withConverter<CareLogAction>($CareLogsTable.$converteraction);
  static const VerificationMeta _loggedAtMeta = const VerificationMeta(
    'loggedAt',
  );
  @override
  late final GeneratedColumn<DateTime> loggedAt = GeneratedColumn<DateTime>(
    'logged_at',
    aliasedName,
    false,
    type: DriftSqlType.dateTime,
    requiredDuringInsert: false,
    defaultValue: currentDateAndTime,
  );
  static const VerificationMeta _fertilizerIdMeta = const VerificationMeta(
    'fertilizerId',
  );
  @override
  late final GeneratedColumn<int> fertilizerId = GeneratedColumn<int>(
    'fertilizer_id',
    aliasedName,
    true,
    type: DriftSqlType.int,
    requiredDuringInsert: false,
    defaultConstraints: GeneratedColumn.constraintIsAlways(
      'REFERENCES fertilizers (id) ON DELETE SET NULL',
    ),
  );
  static const VerificationMeta _dilutionUsedMeta = const VerificationMeta(
    'dilutionUsed',
  );
  @override
  late final GeneratedColumn<String> dilutionUsed = GeneratedColumn<String>(
    'dilution_used',
    aliasedName,
    true,
    type: DriftSqlType.string,
    requiredDuringInsert: false,
  );
  static const VerificationMeta _notesMeta = const VerificationMeta('notes');
  @override
  late final GeneratedColumn<String> notes = GeneratedColumn<String>(
    'notes',
    aliasedName,
    true,
    type: DriftSqlType.string,
    requiredDuringInsert: false,
  );
  @override
  List<GeneratedColumn> get $columns => [
    id,
    plantId,
    scheduleId,
    taskType,
    action,
    loggedAt,
    fertilizerId,
    dilutionUsed,
    notes,
  ];
  @override
  String get aliasedName => _alias ?? actualTableName;
  @override
  String get actualTableName => $name;
  static const String $name = 'care_logs';
  @override
  VerificationContext validateIntegrity(
    Insertable<CareLog> instance, {
    bool isInserting = false,
  }) {
    final context = VerificationContext();
    final data = instance.toColumns(true);
    if (data.containsKey('id')) {
      context.handle(_idMeta, id.isAcceptableOrUnknown(data['id']!, _idMeta));
    }
    if (data.containsKey('plant_id')) {
      context.handle(
        _plantIdMeta,
        plantId.isAcceptableOrUnknown(data['plant_id']!, _plantIdMeta),
      );
    } else if (isInserting) {
      context.missing(_plantIdMeta);
    }
    if (data.containsKey('schedule_id')) {
      context.handle(
        _scheduleIdMeta,
        scheduleId.isAcceptableOrUnknown(data['schedule_id']!, _scheduleIdMeta),
      );
    }
    if (data.containsKey('logged_at')) {
      context.handle(
        _loggedAtMeta,
        loggedAt.isAcceptableOrUnknown(data['logged_at']!, _loggedAtMeta),
      );
    }
    if (data.containsKey('fertilizer_id')) {
      context.handle(
        _fertilizerIdMeta,
        fertilizerId.isAcceptableOrUnknown(
          data['fertilizer_id']!,
          _fertilizerIdMeta,
        ),
      );
    }
    if (data.containsKey('dilution_used')) {
      context.handle(
        _dilutionUsedMeta,
        dilutionUsed.isAcceptableOrUnknown(
          data['dilution_used']!,
          _dilutionUsedMeta,
        ),
      );
    }
    if (data.containsKey('notes')) {
      context.handle(
        _notesMeta,
        notes.isAcceptableOrUnknown(data['notes']!, _notesMeta),
      );
    }
    return context;
  }

  @override
  Set<GeneratedColumn> get $primaryKey => {id};
  @override
  CareLog map(Map<String, dynamic> data, {String? tablePrefix}) {
    final effectivePrefix = tablePrefix != null ? '$tablePrefix.' : '';
    return CareLog(
      id: attachedDatabase.typeMapping.read(
        DriftSqlType.int,
        data['${effectivePrefix}id'],
      )!,
      plantId: attachedDatabase.typeMapping.read(
        DriftSqlType.int,
        data['${effectivePrefix}plant_id'],
      )!,
      scheduleId: attachedDatabase.typeMapping.read(
        DriftSqlType.int,
        data['${effectivePrefix}schedule_id'],
      ),
      taskType: $CareLogsTable.$convertertaskType.fromSql(
        attachedDatabase.typeMapping.read(
          DriftSqlType.string,
          data['${effectivePrefix}task_type'],
        )!,
      ),
      action: $CareLogsTable.$converteraction.fromSql(
        attachedDatabase.typeMapping.read(
          DriftSqlType.string,
          data['${effectivePrefix}action'],
        )!,
      ),
      loggedAt: attachedDatabase.typeMapping.read(
        DriftSqlType.dateTime,
        data['${effectivePrefix}logged_at'],
      )!,
      fertilizerId: attachedDatabase.typeMapping.read(
        DriftSqlType.int,
        data['${effectivePrefix}fertilizer_id'],
      ),
      dilutionUsed: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}dilution_used'],
      ),
      notes: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}notes'],
      ),
    );
  }

  @override
  $CareLogsTable createAlias(String alias) {
    return $CareLogsTable(attachedDatabase, alias);
  }

  static JsonTypeConverter2<CareTaskType, String, String> $convertertaskType =
      const EnumNameConverter<CareTaskType>(CareTaskType.values);
  static JsonTypeConverter2<CareLogAction, String, String> $converteraction =
      const EnumNameConverter<CareLogAction>(CareLogAction.values);
}

class CareLog extends DataClass implements Insertable<CareLog> {
  final int id;
  final int plantId;
  final int? scheduleId;
  final CareTaskType taskType;
  final CareLogAction action;
  final DateTime loggedAt;
  final int? fertilizerId;
  final String? dilutionUsed;
  final String? notes;
  const CareLog({
    required this.id,
    required this.plantId,
    this.scheduleId,
    required this.taskType,
    required this.action,
    required this.loggedAt,
    this.fertilizerId,
    this.dilutionUsed,
    this.notes,
  });
  @override
  Map<String, Expression> toColumns(bool nullToAbsent) {
    final map = <String, Expression>{};
    map['id'] = Variable<int>(id);
    map['plant_id'] = Variable<int>(plantId);
    if (!nullToAbsent || scheduleId != null) {
      map['schedule_id'] = Variable<int>(scheduleId);
    }
    {
      map['task_type'] = Variable<String>(
        $CareLogsTable.$convertertaskType.toSql(taskType),
      );
    }
    {
      map['action'] = Variable<String>(
        $CareLogsTable.$converteraction.toSql(action),
      );
    }
    map['logged_at'] = Variable<DateTime>(loggedAt);
    if (!nullToAbsent || fertilizerId != null) {
      map['fertilizer_id'] = Variable<int>(fertilizerId);
    }
    if (!nullToAbsent || dilutionUsed != null) {
      map['dilution_used'] = Variable<String>(dilutionUsed);
    }
    if (!nullToAbsent || notes != null) {
      map['notes'] = Variable<String>(notes);
    }
    return map;
  }

  CareLogsCompanion toCompanion(bool nullToAbsent) {
    return CareLogsCompanion(
      id: Value(id),
      plantId: Value(plantId),
      scheduleId: scheduleId == null && nullToAbsent
          ? const Value.absent()
          : Value(scheduleId),
      taskType: Value(taskType),
      action: Value(action),
      loggedAt: Value(loggedAt),
      fertilizerId: fertilizerId == null && nullToAbsent
          ? const Value.absent()
          : Value(fertilizerId),
      dilutionUsed: dilutionUsed == null && nullToAbsent
          ? const Value.absent()
          : Value(dilutionUsed),
      notes: notes == null && nullToAbsent
          ? const Value.absent()
          : Value(notes),
    );
  }

  factory CareLog.fromJson(
    Map<String, dynamic> json, {
    ValueSerializer? serializer,
  }) {
    serializer ??= driftRuntimeOptions.defaultSerializer;
    return CareLog(
      id: serializer.fromJson<int>(json['id']),
      plantId: serializer.fromJson<int>(json['plantId']),
      scheduleId: serializer.fromJson<int?>(json['scheduleId']),
      taskType: $CareLogsTable.$convertertaskType.fromJson(
        serializer.fromJson<String>(json['taskType']),
      ),
      action: $CareLogsTable.$converteraction.fromJson(
        serializer.fromJson<String>(json['action']),
      ),
      loggedAt: serializer.fromJson<DateTime>(json['loggedAt']),
      fertilizerId: serializer.fromJson<int?>(json['fertilizerId']),
      dilutionUsed: serializer.fromJson<String?>(json['dilutionUsed']),
      notes: serializer.fromJson<String?>(json['notes']),
    );
  }
  @override
  Map<String, dynamic> toJson({ValueSerializer? serializer}) {
    serializer ??= driftRuntimeOptions.defaultSerializer;
    return <String, dynamic>{
      'id': serializer.toJson<int>(id),
      'plantId': serializer.toJson<int>(plantId),
      'scheduleId': serializer.toJson<int?>(scheduleId),
      'taskType': serializer.toJson<String>(
        $CareLogsTable.$convertertaskType.toJson(taskType),
      ),
      'action': serializer.toJson<String>(
        $CareLogsTable.$converteraction.toJson(action),
      ),
      'loggedAt': serializer.toJson<DateTime>(loggedAt),
      'fertilizerId': serializer.toJson<int?>(fertilizerId),
      'dilutionUsed': serializer.toJson<String?>(dilutionUsed),
      'notes': serializer.toJson<String?>(notes),
    };
  }

  CareLog copyWith({
    int? id,
    int? plantId,
    Value<int?> scheduleId = const Value.absent(),
    CareTaskType? taskType,
    CareLogAction? action,
    DateTime? loggedAt,
    Value<int?> fertilizerId = const Value.absent(),
    Value<String?> dilutionUsed = const Value.absent(),
    Value<String?> notes = const Value.absent(),
  }) => CareLog(
    id: id ?? this.id,
    plantId: plantId ?? this.plantId,
    scheduleId: scheduleId.present ? scheduleId.value : this.scheduleId,
    taskType: taskType ?? this.taskType,
    action: action ?? this.action,
    loggedAt: loggedAt ?? this.loggedAt,
    fertilizerId: fertilizerId.present ? fertilizerId.value : this.fertilizerId,
    dilutionUsed: dilutionUsed.present ? dilutionUsed.value : this.dilutionUsed,
    notes: notes.present ? notes.value : this.notes,
  );
  CareLog copyWithCompanion(CareLogsCompanion data) {
    return CareLog(
      id: data.id.present ? data.id.value : this.id,
      plantId: data.plantId.present ? data.plantId.value : this.plantId,
      scheduleId: data.scheduleId.present
          ? data.scheduleId.value
          : this.scheduleId,
      taskType: data.taskType.present ? data.taskType.value : this.taskType,
      action: data.action.present ? data.action.value : this.action,
      loggedAt: data.loggedAt.present ? data.loggedAt.value : this.loggedAt,
      fertilizerId: data.fertilizerId.present
          ? data.fertilizerId.value
          : this.fertilizerId,
      dilutionUsed: data.dilutionUsed.present
          ? data.dilutionUsed.value
          : this.dilutionUsed,
      notes: data.notes.present ? data.notes.value : this.notes,
    );
  }

  @override
  String toString() {
    return (StringBuffer('CareLog(')
          ..write('id: $id, ')
          ..write('plantId: $plantId, ')
          ..write('scheduleId: $scheduleId, ')
          ..write('taskType: $taskType, ')
          ..write('action: $action, ')
          ..write('loggedAt: $loggedAt, ')
          ..write('fertilizerId: $fertilizerId, ')
          ..write('dilutionUsed: $dilutionUsed, ')
          ..write('notes: $notes')
          ..write(')'))
        .toString();
  }

  @override
  int get hashCode => Object.hash(
    id,
    plantId,
    scheduleId,
    taskType,
    action,
    loggedAt,
    fertilizerId,
    dilutionUsed,
    notes,
  );
  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      (other is CareLog &&
          other.id == this.id &&
          other.plantId == this.plantId &&
          other.scheduleId == this.scheduleId &&
          other.taskType == this.taskType &&
          other.action == this.action &&
          other.loggedAt == this.loggedAt &&
          other.fertilizerId == this.fertilizerId &&
          other.dilutionUsed == this.dilutionUsed &&
          other.notes == this.notes);
}

class CareLogsCompanion extends UpdateCompanion<CareLog> {
  final Value<int> id;
  final Value<int> plantId;
  final Value<int?> scheduleId;
  final Value<CareTaskType> taskType;
  final Value<CareLogAction> action;
  final Value<DateTime> loggedAt;
  final Value<int?> fertilizerId;
  final Value<String?> dilutionUsed;
  final Value<String?> notes;
  const CareLogsCompanion({
    this.id = const Value.absent(),
    this.plantId = const Value.absent(),
    this.scheduleId = const Value.absent(),
    this.taskType = const Value.absent(),
    this.action = const Value.absent(),
    this.loggedAt = const Value.absent(),
    this.fertilizerId = const Value.absent(),
    this.dilutionUsed = const Value.absent(),
    this.notes = const Value.absent(),
  });
  CareLogsCompanion.insert({
    this.id = const Value.absent(),
    required int plantId,
    this.scheduleId = const Value.absent(),
    required CareTaskType taskType,
    required CareLogAction action,
    this.loggedAt = const Value.absent(),
    this.fertilizerId = const Value.absent(),
    this.dilutionUsed = const Value.absent(),
    this.notes = const Value.absent(),
  }) : plantId = Value(plantId),
       taskType = Value(taskType),
       action = Value(action);
  static Insertable<CareLog> custom({
    Expression<int>? id,
    Expression<int>? plantId,
    Expression<int>? scheduleId,
    Expression<String>? taskType,
    Expression<String>? action,
    Expression<DateTime>? loggedAt,
    Expression<int>? fertilizerId,
    Expression<String>? dilutionUsed,
    Expression<String>? notes,
  }) {
    return RawValuesInsertable({
      if (id != null) 'id': id,
      if (plantId != null) 'plant_id': plantId,
      if (scheduleId != null) 'schedule_id': scheduleId,
      if (taskType != null) 'task_type': taskType,
      if (action != null) 'action': action,
      if (loggedAt != null) 'logged_at': loggedAt,
      if (fertilizerId != null) 'fertilizer_id': fertilizerId,
      if (dilutionUsed != null) 'dilution_used': dilutionUsed,
      if (notes != null) 'notes': notes,
    });
  }

  CareLogsCompanion copyWith({
    Value<int>? id,
    Value<int>? plantId,
    Value<int?>? scheduleId,
    Value<CareTaskType>? taskType,
    Value<CareLogAction>? action,
    Value<DateTime>? loggedAt,
    Value<int?>? fertilizerId,
    Value<String?>? dilutionUsed,
    Value<String?>? notes,
  }) {
    return CareLogsCompanion(
      id: id ?? this.id,
      plantId: plantId ?? this.plantId,
      scheduleId: scheduleId ?? this.scheduleId,
      taskType: taskType ?? this.taskType,
      action: action ?? this.action,
      loggedAt: loggedAt ?? this.loggedAt,
      fertilizerId: fertilizerId ?? this.fertilizerId,
      dilutionUsed: dilutionUsed ?? this.dilutionUsed,
      notes: notes ?? this.notes,
    );
  }

  @override
  Map<String, Expression> toColumns(bool nullToAbsent) {
    final map = <String, Expression>{};
    if (id.present) {
      map['id'] = Variable<int>(id.value);
    }
    if (plantId.present) {
      map['plant_id'] = Variable<int>(plantId.value);
    }
    if (scheduleId.present) {
      map['schedule_id'] = Variable<int>(scheduleId.value);
    }
    if (taskType.present) {
      map['task_type'] = Variable<String>(
        $CareLogsTable.$convertertaskType.toSql(taskType.value),
      );
    }
    if (action.present) {
      map['action'] = Variable<String>(
        $CareLogsTable.$converteraction.toSql(action.value),
      );
    }
    if (loggedAt.present) {
      map['logged_at'] = Variable<DateTime>(loggedAt.value);
    }
    if (fertilizerId.present) {
      map['fertilizer_id'] = Variable<int>(fertilizerId.value);
    }
    if (dilutionUsed.present) {
      map['dilution_used'] = Variable<String>(dilutionUsed.value);
    }
    if (notes.present) {
      map['notes'] = Variable<String>(notes.value);
    }
    return map;
  }

  @override
  String toString() {
    return (StringBuffer('CareLogsCompanion(')
          ..write('id: $id, ')
          ..write('plantId: $plantId, ')
          ..write('scheduleId: $scheduleId, ')
          ..write('taskType: $taskType, ')
          ..write('action: $action, ')
          ..write('loggedAt: $loggedAt, ')
          ..write('fertilizerId: $fertilizerId, ')
          ..write('dilutionUsed: $dilutionUsed, ')
          ..write('notes: $notes')
          ..write(')'))
        .toString();
  }
}

class $GrowthPhotosTable extends GrowthPhotos
    with TableInfo<$GrowthPhotosTable, GrowthPhoto> {
  @override
  final GeneratedDatabase attachedDatabase;
  final String? _alias;
  $GrowthPhotosTable(this.attachedDatabase, [this._alias]);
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
  static const VerificationMeta _plantIdMeta = const VerificationMeta(
    'plantId',
  );
  @override
  late final GeneratedColumn<int> plantId = GeneratedColumn<int>(
    'plant_id',
    aliasedName,
    false,
    type: DriftSqlType.int,
    requiredDuringInsert: true,
    defaultConstraints: GeneratedColumn.constraintIsAlways(
      'REFERENCES plants (id) ON DELETE CASCADE',
    ),
  );
  static const VerificationMeta _filePathMeta = const VerificationMeta(
    'filePath',
  );
  @override
  late final GeneratedColumn<String> filePath = GeneratedColumn<String>(
    'file_path',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _takenAtMeta = const VerificationMeta(
    'takenAt',
  );
  @override
  late final GeneratedColumn<DateTime> takenAt = GeneratedColumn<DateTime>(
    'taken_at',
    aliasedName,
    false,
    type: DriftSqlType.dateTime,
    requiredDuringInsert: false,
    defaultValue: currentDateAndTime,
  );
  static const VerificationMeta _noteMeta = const VerificationMeta('note');
  @override
  late final GeneratedColumn<String> note = GeneratedColumn<String>(
    'note',
    aliasedName,
    true,
    type: DriftSqlType.string,
    requiredDuringInsert: false,
  );
  @override
  List<GeneratedColumn> get $columns => [id, plantId, filePath, takenAt, note];
  @override
  String get aliasedName => _alias ?? actualTableName;
  @override
  String get actualTableName => $name;
  static const String $name = 'growth_photos';
  @override
  VerificationContext validateIntegrity(
    Insertable<GrowthPhoto> instance, {
    bool isInserting = false,
  }) {
    final context = VerificationContext();
    final data = instance.toColumns(true);
    if (data.containsKey('id')) {
      context.handle(_idMeta, id.isAcceptableOrUnknown(data['id']!, _idMeta));
    }
    if (data.containsKey('plant_id')) {
      context.handle(
        _plantIdMeta,
        plantId.isAcceptableOrUnknown(data['plant_id']!, _plantIdMeta),
      );
    } else if (isInserting) {
      context.missing(_plantIdMeta);
    }
    if (data.containsKey('file_path')) {
      context.handle(
        _filePathMeta,
        filePath.isAcceptableOrUnknown(data['file_path']!, _filePathMeta),
      );
    } else if (isInserting) {
      context.missing(_filePathMeta);
    }
    if (data.containsKey('taken_at')) {
      context.handle(
        _takenAtMeta,
        takenAt.isAcceptableOrUnknown(data['taken_at']!, _takenAtMeta),
      );
    }
    if (data.containsKey('note')) {
      context.handle(
        _noteMeta,
        note.isAcceptableOrUnknown(data['note']!, _noteMeta),
      );
    }
    return context;
  }

  @override
  Set<GeneratedColumn> get $primaryKey => {id};
  @override
  GrowthPhoto map(Map<String, dynamic> data, {String? tablePrefix}) {
    final effectivePrefix = tablePrefix != null ? '$tablePrefix.' : '';
    return GrowthPhoto(
      id: attachedDatabase.typeMapping.read(
        DriftSqlType.int,
        data['${effectivePrefix}id'],
      )!,
      plantId: attachedDatabase.typeMapping.read(
        DriftSqlType.int,
        data['${effectivePrefix}plant_id'],
      )!,
      filePath: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}file_path'],
      )!,
      takenAt: attachedDatabase.typeMapping.read(
        DriftSqlType.dateTime,
        data['${effectivePrefix}taken_at'],
      )!,
      note: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}note'],
      ),
    );
  }

  @override
  $GrowthPhotosTable createAlias(String alias) {
    return $GrowthPhotosTable(attachedDatabase, alias);
  }
}

class GrowthPhoto extends DataClass implements Insertable<GrowthPhoto> {
  final int id;
  final int plantId;
  final String filePath;
  final DateTime takenAt;
  final String? note;
  const GrowthPhoto({
    required this.id,
    required this.plantId,
    required this.filePath,
    required this.takenAt,
    this.note,
  });
  @override
  Map<String, Expression> toColumns(bool nullToAbsent) {
    final map = <String, Expression>{};
    map['id'] = Variable<int>(id);
    map['plant_id'] = Variable<int>(plantId);
    map['file_path'] = Variable<String>(filePath);
    map['taken_at'] = Variable<DateTime>(takenAt);
    if (!nullToAbsent || note != null) {
      map['note'] = Variable<String>(note);
    }
    return map;
  }

  GrowthPhotosCompanion toCompanion(bool nullToAbsent) {
    return GrowthPhotosCompanion(
      id: Value(id),
      plantId: Value(plantId),
      filePath: Value(filePath),
      takenAt: Value(takenAt),
      note: note == null && nullToAbsent ? const Value.absent() : Value(note),
    );
  }

  factory GrowthPhoto.fromJson(
    Map<String, dynamic> json, {
    ValueSerializer? serializer,
  }) {
    serializer ??= driftRuntimeOptions.defaultSerializer;
    return GrowthPhoto(
      id: serializer.fromJson<int>(json['id']),
      plantId: serializer.fromJson<int>(json['plantId']),
      filePath: serializer.fromJson<String>(json['filePath']),
      takenAt: serializer.fromJson<DateTime>(json['takenAt']),
      note: serializer.fromJson<String?>(json['note']),
    );
  }
  @override
  Map<String, dynamic> toJson({ValueSerializer? serializer}) {
    serializer ??= driftRuntimeOptions.defaultSerializer;
    return <String, dynamic>{
      'id': serializer.toJson<int>(id),
      'plantId': serializer.toJson<int>(plantId),
      'filePath': serializer.toJson<String>(filePath),
      'takenAt': serializer.toJson<DateTime>(takenAt),
      'note': serializer.toJson<String?>(note),
    };
  }

  GrowthPhoto copyWith({
    int? id,
    int? plantId,
    String? filePath,
    DateTime? takenAt,
    Value<String?> note = const Value.absent(),
  }) => GrowthPhoto(
    id: id ?? this.id,
    plantId: plantId ?? this.plantId,
    filePath: filePath ?? this.filePath,
    takenAt: takenAt ?? this.takenAt,
    note: note.present ? note.value : this.note,
  );
  GrowthPhoto copyWithCompanion(GrowthPhotosCompanion data) {
    return GrowthPhoto(
      id: data.id.present ? data.id.value : this.id,
      plantId: data.plantId.present ? data.plantId.value : this.plantId,
      filePath: data.filePath.present ? data.filePath.value : this.filePath,
      takenAt: data.takenAt.present ? data.takenAt.value : this.takenAt,
      note: data.note.present ? data.note.value : this.note,
    );
  }

  @override
  String toString() {
    return (StringBuffer('GrowthPhoto(')
          ..write('id: $id, ')
          ..write('plantId: $plantId, ')
          ..write('filePath: $filePath, ')
          ..write('takenAt: $takenAt, ')
          ..write('note: $note')
          ..write(')'))
        .toString();
  }

  @override
  int get hashCode => Object.hash(id, plantId, filePath, takenAt, note);
  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      (other is GrowthPhoto &&
          other.id == this.id &&
          other.plantId == this.plantId &&
          other.filePath == this.filePath &&
          other.takenAt == this.takenAt &&
          other.note == this.note);
}

class GrowthPhotosCompanion extends UpdateCompanion<GrowthPhoto> {
  final Value<int> id;
  final Value<int> plantId;
  final Value<String> filePath;
  final Value<DateTime> takenAt;
  final Value<String?> note;
  const GrowthPhotosCompanion({
    this.id = const Value.absent(),
    this.plantId = const Value.absent(),
    this.filePath = const Value.absent(),
    this.takenAt = const Value.absent(),
    this.note = const Value.absent(),
  });
  GrowthPhotosCompanion.insert({
    this.id = const Value.absent(),
    required int plantId,
    required String filePath,
    this.takenAt = const Value.absent(),
    this.note = const Value.absent(),
  }) : plantId = Value(plantId),
       filePath = Value(filePath);
  static Insertable<GrowthPhoto> custom({
    Expression<int>? id,
    Expression<int>? plantId,
    Expression<String>? filePath,
    Expression<DateTime>? takenAt,
    Expression<String>? note,
  }) {
    return RawValuesInsertable({
      if (id != null) 'id': id,
      if (plantId != null) 'plant_id': plantId,
      if (filePath != null) 'file_path': filePath,
      if (takenAt != null) 'taken_at': takenAt,
      if (note != null) 'note': note,
    });
  }

  GrowthPhotosCompanion copyWith({
    Value<int>? id,
    Value<int>? plantId,
    Value<String>? filePath,
    Value<DateTime>? takenAt,
    Value<String?>? note,
  }) {
    return GrowthPhotosCompanion(
      id: id ?? this.id,
      plantId: plantId ?? this.plantId,
      filePath: filePath ?? this.filePath,
      takenAt: takenAt ?? this.takenAt,
      note: note ?? this.note,
    );
  }

  @override
  Map<String, Expression> toColumns(bool nullToAbsent) {
    final map = <String, Expression>{};
    if (id.present) {
      map['id'] = Variable<int>(id.value);
    }
    if (plantId.present) {
      map['plant_id'] = Variable<int>(plantId.value);
    }
    if (filePath.present) {
      map['file_path'] = Variable<String>(filePath.value);
    }
    if (takenAt.present) {
      map['taken_at'] = Variable<DateTime>(takenAt.value);
    }
    if (note.present) {
      map['note'] = Variable<String>(note.value);
    }
    return map;
  }

  @override
  String toString() {
    return (StringBuffer('GrowthPhotosCompanion(')
          ..write('id: $id, ')
          ..write('plantId: $plantId, ')
          ..write('filePath: $filePath, ')
          ..write('takenAt: $takenAt, ')
          ..write('note: $note')
          ..write(')'))
        .toString();
  }
}

class $PropagationsTable extends Propagations
    with TableInfo<$PropagationsTable, Propagation> {
  @override
  final GeneratedDatabase attachedDatabase;
  final String? _alias;
  $PropagationsTable(this.attachedDatabase, [this._alias]);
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
  static const VerificationMeta _parentPlantIdMeta = const VerificationMeta(
    'parentPlantId',
  );
  @override
  late final GeneratedColumn<int> parentPlantId = GeneratedColumn<int>(
    'parent_plant_id',
    aliasedName,
    true,
    type: DriftSqlType.int,
    requiredDuringInsert: false,
    defaultConstraints: GeneratedColumn.constraintIsAlways(
      'REFERENCES plants (id) ON DELETE SET NULL',
    ),
  );
  static const VerificationMeta _nameMeta = const VerificationMeta('name');
  @override
  late final GeneratedColumn<String> name = GeneratedColumn<String>(
    'name',
    aliasedName,
    false,
    additionalChecks: GeneratedColumn.checkTextLength(
      minTextLength: 1,
      maxTextLength: 100,
    ),
    type: DriftSqlType.string,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _speciesNameMeta = const VerificationMeta(
    'speciesName',
  );
  @override
  late final GeneratedColumn<String> speciesName = GeneratedColumn<String>(
    'species_name',
    aliasedName,
    true,
    type: DriftSqlType.string,
    requiredDuringInsert: false,
  );
  @override
  late final GeneratedColumnWithTypeConverter<PropagationMedium, String>
  medium = GeneratedColumn<String>(
    'medium',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: true,
  ).withConverter<PropagationMedium>($PropagationsTable.$convertermedium);
  static const VerificationMeta _containerNoteMeta = const VerificationMeta(
    'containerNote',
  );
  @override
  late final GeneratedColumn<String> containerNote = GeneratedColumn<String>(
    'container_note',
    aliasedName,
    true,
    type: DriftSqlType.string,
    requiredDuringInsert: false,
  );
  @override
  late final GeneratedColumnWithTypeConverter<PropagationStage, String> stage =
      GeneratedColumn<String>(
        'stage',
        aliasedName,
        false,
        type: DriftSqlType.string,
        requiredDuringInsert: false,
        clientDefault: () => PropagationStage.cutting.name,
      ).withConverter<PropagationStage>($PropagationsTable.$converterstage);
  static const VerificationMeta _startedAtMeta = const VerificationMeta(
    'startedAt',
  );
  @override
  late final GeneratedColumn<DateTime> startedAt = GeneratedColumn<DateTime>(
    'started_at',
    aliasedName,
    false,
    type: DriftSqlType.dateTime,
    requiredDuringInsert: false,
    defaultValue: currentDateAndTime,
  );
  static const VerificationMeta _waterRefreshIntervalDaysMeta =
      const VerificationMeta('waterRefreshIntervalDays');
  @override
  late final GeneratedColumn<int> waterRefreshIntervalDays =
      GeneratedColumn<int>(
        'water_refresh_interval_days',
        aliasedName,
        true,
        type: DriftSqlType.int,
        requiredDuringInsert: false,
      );
  static const VerificationMeta _nextWaterRefreshAtMeta =
      const VerificationMeta('nextWaterRefreshAt');
  @override
  late final GeneratedColumn<DateTime> nextWaterRefreshAt =
      GeneratedColumn<DateTime>(
        'next_water_refresh_at',
        aliasedName,
        true,
        type: DriftSqlType.dateTime,
        requiredDuringInsert: false,
      );
  static const VerificationMeta _photoPathMeta = const VerificationMeta(
    'photoPath',
  );
  @override
  late final GeneratedColumn<String> photoPath = GeneratedColumn<String>(
    'photo_path',
    aliasedName,
    true,
    type: DriftSqlType.string,
    requiredDuringInsert: false,
  );
  static const VerificationMeta _notesMeta = const VerificationMeta('notes');
  @override
  late final GeneratedColumn<String> notes = GeneratedColumn<String>(
    'notes',
    aliasedName,
    true,
    type: DriftSqlType.string,
    requiredDuringInsert: false,
  );
  @override
  List<GeneratedColumn> get $columns => [
    id,
    parentPlantId,
    name,
    speciesName,
    medium,
    containerNote,
    stage,
    startedAt,
    waterRefreshIntervalDays,
    nextWaterRefreshAt,
    photoPath,
    notes,
  ];
  @override
  String get aliasedName => _alias ?? actualTableName;
  @override
  String get actualTableName => $name;
  static const String $name = 'propagations';
  @override
  VerificationContext validateIntegrity(
    Insertable<Propagation> instance, {
    bool isInserting = false,
  }) {
    final context = VerificationContext();
    final data = instance.toColumns(true);
    if (data.containsKey('id')) {
      context.handle(_idMeta, id.isAcceptableOrUnknown(data['id']!, _idMeta));
    }
    if (data.containsKey('parent_plant_id')) {
      context.handle(
        _parentPlantIdMeta,
        parentPlantId.isAcceptableOrUnknown(
          data['parent_plant_id']!,
          _parentPlantIdMeta,
        ),
      );
    }
    if (data.containsKey('name')) {
      context.handle(
        _nameMeta,
        name.isAcceptableOrUnknown(data['name']!, _nameMeta),
      );
    } else if (isInserting) {
      context.missing(_nameMeta);
    }
    if (data.containsKey('species_name')) {
      context.handle(
        _speciesNameMeta,
        speciesName.isAcceptableOrUnknown(
          data['species_name']!,
          _speciesNameMeta,
        ),
      );
    }
    if (data.containsKey('container_note')) {
      context.handle(
        _containerNoteMeta,
        containerNote.isAcceptableOrUnknown(
          data['container_note']!,
          _containerNoteMeta,
        ),
      );
    }
    if (data.containsKey('started_at')) {
      context.handle(
        _startedAtMeta,
        startedAt.isAcceptableOrUnknown(data['started_at']!, _startedAtMeta),
      );
    }
    if (data.containsKey('water_refresh_interval_days')) {
      context.handle(
        _waterRefreshIntervalDaysMeta,
        waterRefreshIntervalDays.isAcceptableOrUnknown(
          data['water_refresh_interval_days']!,
          _waterRefreshIntervalDaysMeta,
        ),
      );
    }
    if (data.containsKey('next_water_refresh_at')) {
      context.handle(
        _nextWaterRefreshAtMeta,
        nextWaterRefreshAt.isAcceptableOrUnknown(
          data['next_water_refresh_at']!,
          _nextWaterRefreshAtMeta,
        ),
      );
    }
    if (data.containsKey('photo_path')) {
      context.handle(
        _photoPathMeta,
        photoPath.isAcceptableOrUnknown(data['photo_path']!, _photoPathMeta),
      );
    }
    if (data.containsKey('notes')) {
      context.handle(
        _notesMeta,
        notes.isAcceptableOrUnknown(data['notes']!, _notesMeta),
      );
    }
    return context;
  }

  @override
  Set<GeneratedColumn> get $primaryKey => {id};
  @override
  Propagation map(Map<String, dynamic> data, {String? tablePrefix}) {
    final effectivePrefix = tablePrefix != null ? '$tablePrefix.' : '';
    return Propagation(
      id: attachedDatabase.typeMapping.read(
        DriftSqlType.int,
        data['${effectivePrefix}id'],
      )!,
      parentPlantId: attachedDatabase.typeMapping.read(
        DriftSqlType.int,
        data['${effectivePrefix}parent_plant_id'],
      ),
      name: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}name'],
      )!,
      speciesName: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}species_name'],
      ),
      medium: $PropagationsTable.$convertermedium.fromSql(
        attachedDatabase.typeMapping.read(
          DriftSqlType.string,
          data['${effectivePrefix}medium'],
        )!,
      ),
      containerNote: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}container_note'],
      ),
      stage: $PropagationsTable.$converterstage.fromSql(
        attachedDatabase.typeMapping.read(
          DriftSqlType.string,
          data['${effectivePrefix}stage'],
        )!,
      ),
      startedAt: attachedDatabase.typeMapping.read(
        DriftSqlType.dateTime,
        data['${effectivePrefix}started_at'],
      )!,
      waterRefreshIntervalDays: attachedDatabase.typeMapping.read(
        DriftSqlType.int,
        data['${effectivePrefix}water_refresh_interval_days'],
      ),
      nextWaterRefreshAt: attachedDatabase.typeMapping.read(
        DriftSqlType.dateTime,
        data['${effectivePrefix}next_water_refresh_at'],
      ),
      photoPath: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}photo_path'],
      ),
      notes: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}notes'],
      ),
    );
  }

  @override
  $PropagationsTable createAlias(String alias) {
    return $PropagationsTable(attachedDatabase, alias);
  }

  static JsonTypeConverter2<PropagationMedium, String, String>
  $convertermedium = const EnumNameConverter<PropagationMedium>(
    PropagationMedium.values,
  );
  static JsonTypeConverter2<PropagationStage, String, String> $converterstage =
      const EnumNameConverter<PropagationStage>(PropagationStage.values);
}

class Propagation extends DataClass implements Insertable<Propagation> {
  final int id;
  final int? parentPlantId;
  final String name;
  final String? speciesName;
  final PropagationMedium medium;
  final String? containerNote;
  final PropagationStage stage;
  final DateTime startedAt;
  final int? waterRefreshIntervalDays;
  final DateTime? nextWaterRefreshAt;
  final String? photoPath;
  final String? notes;
  const Propagation({
    required this.id,
    this.parentPlantId,
    required this.name,
    this.speciesName,
    required this.medium,
    this.containerNote,
    required this.stage,
    required this.startedAt,
    this.waterRefreshIntervalDays,
    this.nextWaterRefreshAt,
    this.photoPath,
    this.notes,
  });
  @override
  Map<String, Expression> toColumns(bool nullToAbsent) {
    final map = <String, Expression>{};
    map['id'] = Variable<int>(id);
    if (!nullToAbsent || parentPlantId != null) {
      map['parent_plant_id'] = Variable<int>(parentPlantId);
    }
    map['name'] = Variable<String>(name);
    if (!nullToAbsent || speciesName != null) {
      map['species_name'] = Variable<String>(speciesName);
    }
    {
      map['medium'] = Variable<String>(
        $PropagationsTable.$convertermedium.toSql(medium),
      );
    }
    if (!nullToAbsent || containerNote != null) {
      map['container_note'] = Variable<String>(containerNote);
    }
    {
      map['stage'] = Variable<String>(
        $PropagationsTable.$converterstage.toSql(stage),
      );
    }
    map['started_at'] = Variable<DateTime>(startedAt);
    if (!nullToAbsent || waterRefreshIntervalDays != null) {
      map['water_refresh_interval_days'] = Variable<int>(
        waterRefreshIntervalDays,
      );
    }
    if (!nullToAbsent || nextWaterRefreshAt != null) {
      map['next_water_refresh_at'] = Variable<DateTime>(nextWaterRefreshAt);
    }
    if (!nullToAbsent || photoPath != null) {
      map['photo_path'] = Variable<String>(photoPath);
    }
    if (!nullToAbsent || notes != null) {
      map['notes'] = Variable<String>(notes);
    }
    return map;
  }

  PropagationsCompanion toCompanion(bool nullToAbsent) {
    return PropagationsCompanion(
      id: Value(id),
      parentPlantId: parentPlantId == null && nullToAbsent
          ? const Value.absent()
          : Value(parentPlantId),
      name: Value(name),
      speciesName: speciesName == null && nullToAbsent
          ? const Value.absent()
          : Value(speciesName),
      medium: Value(medium),
      containerNote: containerNote == null && nullToAbsent
          ? const Value.absent()
          : Value(containerNote),
      stage: Value(stage),
      startedAt: Value(startedAt),
      waterRefreshIntervalDays: waterRefreshIntervalDays == null && nullToAbsent
          ? const Value.absent()
          : Value(waterRefreshIntervalDays),
      nextWaterRefreshAt: nextWaterRefreshAt == null && nullToAbsent
          ? const Value.absent()
          : Value(nextWaterRefreshAt),
      photoPath: photoPath == null && nullToAbsent
          ? const Value.absent()
          : Value(photoPath),
      notes: notes == null && nullToAbsent
          ? const Value.absent()
          : Value(notes),
    );
  }

  factory Propagation.fromJson(
    Map<String, dynamic> json, {
    ValueSerializer? serializer,
  }) {
    serializer ??= driftRuntimeOptions.defaultSerializer;
    return Propagation(
      id: serializer.fromJson<int>(json['id']),
      parentPlantId: serializer.fromJson<int?>(json['parentPlantId']),
      name: serializer.fromJson<String>(json['name']),
      speciesName: serializer.fromJson<String?>(json['speciesName']),
      medium: $PropagationsTable.$convertermedium.fromJson(
        serializer.fromJson<String>(json['medium']),
      ),
      containerNote: serializer.fromJson<String?>(json['containerNote']),
      stage: $PropagationsTable.$converterstage.fromJson(
        serializer.fromJson<String>(json['stage']),
      ),
      startedAt: serializer.fromJson<DateTime>(json['startedAt']),
      waterRefreshIntervalDays: serializer.fromJson<int?>(
        json['waterRefreshIntervalDays'],
      ),
      nextWaterRefreshAt: serializer.fromJson<DateTime?>(
        json['nextWaterRefreshAt'],
      ),
      photoPath: serializer.fromJson<String?>(json['photoPath']),
      notes: serializer.fromJson<String?>(json['notes']),
    );
  }
  @override
  Map<String, dynamic> toJson({ValueSerializer? serializer}) {
    serializer ??= driftRuntimeOptions.defaultSerializer;
    return <String, dynamic>{
      'id': serializer.toJson<int>(id),
      'parentPlantId': serializer.toJson<int?>(parentPlantId),
      'name': serializer.toJson<String>(name),
      'speciesName': serializer.toJson<String?>(speciesName),
      'medium': serializer.toJson<String>(
        $PropagationsTable.$convertermedium.toJson(medium),
      ),
      'containerNote': serializer.toJson<String?>(containerNote),
      'stage': serializer.toJson<String>(
        $PropagationsTable.$converterstage.toJson(stage),
      ),
      'startedAt': serializer.toJson<DateTime>(startedAt),
      'waterRefreshIntervalDays': serializer.toJson<int?>(
        waterRefreshIntervalDays,
      ),
      'nextWaterRefreshAt': serializer.toJson<DateTime?>(nextWaterRefreshAt),
      'photoPath': serializer.toJson<String?>(photoPath),
      'notes': serializer.toJson<String?>(notes),
    };
  }

  Propagation copyWith({
    int? id,
    Value<int?> parentPlantId = const Value.absent(),
    String? name,
    Value<String?> speciesName = const Value.absent(),
    PropagationMedium? medium,
    Value<String?> containerNote = const Value.absent(),
    PropagationStage? stage,
    DateTime? startedAt,
    Value<int?> waterRefreshIntervalDays = const Value.absent(),
    Value<DateTime?> nextWaterRefreshAt = const Value.absent(),
    Value<String?> photoPath = const Value.absent(),
    Value<String?> notes = const Value.absent(),
  }) => Propagation(
    id: id ?? this.id,
    parentPlantId: parentPlantId.present
        ? parentPlantId.value
        : this.parentPlantId,
    name: name ?? this.name,
    speciesName: speciesName.present ? speciesName.value : this.speciesName,
    medium: medium ?? this.medium,
    containerNote: containerNote.present
        ? containerNote.value
        : this.containerNote,
    stage: stage ?? this.stage,
    startedAt: startedAt ?? this.startedAt,
    waterRefreshIntervalDays: waterRefreshIntervalDays.present
        ? waterRefreshIntervalDays.value
        : this.waterRefreshIntervalDays,
    nextWaterRefreshAt: nextWaterRefreshAt.present
        ? nextWaterRefreshAt.value
        : this.nextWaterRefreshAt,
    photoPath: photoPath.present ? photoPath.value : this.photoPath,
    notes: notes.present ? notes.value : this.notes,
  );
  Propagation copyWithCompanion(PropagationsCompanion data) {
    return Propagation(
      id: data.id.present ? data.id.value : this.id,
      parentPlantId: data.parentPlantId.present
          ? data.parentPlantId.value
          : this.parentPlantId,
      name: data.name.present ? data.name.value : this.name,
      speciesName: data.speciesName.present
          ? data.speciesName.value
          : this.speciesName,
      medium: data.medium.present ? data.medium.value : this.medium,
      containerNote: data.containerNote.present
          ? data.containerNote.value
          : this.containerNote,
      stage: data.stage.present ? data.stage.value : this.stage,
      startedAt: data.startedAt.present ? data.startedAt.value : this.startedAt,
      waterRefreshIntervalDays: data.waterRefreshIntervalDays.present
          ? data.waterRefreshIntervalDays.value
          : this.waterRefreshIntervalDays,
      nextWaterRefreshAt: data.nextWaterRefreshAt.present
          ? data.nextWaterRefreshAt.value
          : this.nextWaterRefreshAt,
      photoPath: data.photoPath.present ? data.photoPath.value : this.photoPath,
      notes: data.notes.present ? data.notes.value : this.notes,
    );
  }

  @override
  String toString() {
    return (StringBuffer('Propagation(')
          ..write('id: $id, ')
          ..write('parentPlantId: $parentPlantId, ')
          ..write('name: $name, ')
          ..write('speciesName: $speciesName, ')
          ..write('medium: $medium, ')
          ..write('containerNote: $containerNote, ')
          ..write('stage: $stage, ')
          ..write('startedAt: $startedAt, ')
          ..write('waterRefreshIntervalDays: $waterRefreshIntervalDays, ')
          ..write('nextWaterRefreshAt: $nextWaterRefreshAt, ')
          ..write('photoPath: $photoPath, ')
          ..write('notes: $notes')
          ..write(')'))
        .toString();
  }

  @override
  int get hashCode => Object.hash(
    id,
    parentPlantId,
    name,
    speciesName,
    medium,
    containerNote,
    stage,
    startedAt,
    waterRefreshIntervalDays,
    nextWaterRefreshAt,
    photoPath,
    notes,
  );
  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      (other is Propagation &&
          other.id == this.id &&
          other.parentPlantId == this.parentPlantId &&
          other.name == this.name &&
          other.speciesName == this.speciesName &&
          other.medium == this.medium &&
          other.containerNote == this.containerNote &&
          other.stage == this.stage &&
          other.startedAt == this.startedAt &&
          other.waterRefreshIntervalDays == this.waterRefreshIntervalDays &&
          other.nextWaterRefreshAt == this.nextWaterRefreshAt &&
          other.photoPath == this.photoPath &&
          other.notes == this.notes);
}

class PropagationsCompanion extends UpdateCompanion<Propagation> {
  final Value<int> id;
  final Value<int?> parentPlantId;
  final Value<String> name;
  final Value<String?> speciesName;
  final Value<PropagationMedium> medium;
  final Value<String?> containerNote;
  final Value<PropagationStage> stage;
  final Value<DateTime> startedAt;
  final Value<int?> waterRefreshIntervalDays;
  final Value<DateTime?> nextWaterRefreshAt;
  final Value<String?> photoPath;
  final Value<String?> notes;
  const PropagationsCompanion({
    this.id = const Value.absent(),
    this.parentPlantId = const Value.absent(),
    this.name = const Value.absent(),
    this.speciesName = const Value.absent(),
    this.medium = const Value.absent(),
    this.containerNote = const Value.absent(),
    this.stage = const Value.absent(),
    this.startedAt = const Value.absent(),
    this.waterRefreshIntervalDays = const Value.absent(),
    this.nextWaterRefreshAt = const Value.absent(),
    this.photoPath = const Value.absent(),
    this.notes = const Value.absent(),
  });
  PropagationsCompanion.insert({
    this.id = const Value.absent(),
    this.parentPlantId = const Value.absent(),
    required String name,
    this.speciesName = const Value.absent(),
    required PropagationMedium medium,
    this.containerNote = const Value.absent(),
    this.stage = const Value.absent(),
    this.startedAt = const Value.absent(),
    this.waterRefreshIntervalDays = const Value.absent(),
    this.nextWaterRefreshAt = const Value.absent(),
    this.photoPath = const Value.absent(),
    this.notes = const Value.absent(),
  }) : name = Value(name),
       medium = Value(medium);
  static Insertable<Propagation> custom({
    Expression<int>? id,
    Expression<int>? parentPlantId,
    Expression<String>? name,
    Expression<String>? speciesName,
    Expression<String>? medium,
    Expression<String>? containerNote,
    Expression<String>? stage,
    Expression<DateTime>? startedAt,
    Expression<int>? waterRefreshIntervalDays,
    Expression<DateTime>? nextWaterRefreshAt,
    Expression<String>? photoPath,
    Expression<String>? notes,
  }) {
    return RawValuesInsertable({
      if (id != null) 'id': id,
      if (parentPlantId != null) 'parent_plant_id': parentPlantId,
      if (name != null) 'name': name,
      if (speciesName != null) 'species_name': speciesName,
      if (medium != null) 'medium': medium,
      if (containerNote != null) 'container_note': containerNote,
      if (stage != null) 'stage': stage,
      if (startedAt != null) 'started_at': startedAt,
      if (waterRefreshIntervalDays != null)
        'water_refresh_interval_days': waterRefreshIntervalDays,
      if (nextWaterRefreshAt != null)
        'next_water_refresh_at': nextWaterRefreshAt,
      if (photoPath != null) 'photo_path': photoPath,
      if (notes != null) 'notes': notes,
    });
  }

  PropagationsCompanion copyWith({
    Value<int>? id,
    Value<int?>? parentPlantId,
    Value<String>? name,
    Value<String?>? speciesName,
    Value<PropagationMedium>? medium,
    Value<String?>? containerNote,
    Value<PropagationStage>? stage,
    Value<DateTime>? startedAt,
    Value<int?>? waterRefreshIntervalDays,
    Value<DateTime?>? nextWaterRefreshAt,
    Value<String?>? photoPath,
    Value<String?>? notes,
  }) {
    return PropagationsCompanion(
      id: id ?? this.id,
      parentPlantId: parentPlantId ?? this.parentPlantId,
      name: name ?? this.name,
      speciesName: speciesName ?? this.speciesName,
      medium: medium ?? this.medium,
      containerNote: containerNote ?? this.containerNote,
      stage: stage ?? this.stage,
      startedAt: startedAt ?? this.startedAt,
      waterRefreshIntervalDays:
          waterRefreshIntervalDays ?? this.waterRefreshIntervalDays,
      nextWaterRefreshAt: nextWaterRefreshAt ?? this.nextWaterRefreshAt,
      photoPath: photoPath ?? this.photoPath,
      notes: notes ?? this.notes,
    );
  }

  @override
  Map<String, Expression> toColumns(bool nullToAbsent) {
    final map = <String, Expression>{};
    if (id.present) {
      map['id'] = Variable<int>(id.value);
    }
    if (parentPlantId.present) {
      map['parent_plant_id'] = Variable<int>(parentPlantId.value);
    }
    if (name.present) {
      map['name'] = Variable<String>(name.value);
    }
    if (speciesName.present) {
      map['species_name'] = Variable<String>(speciesName.value);
    }
    if (medium.present) {
      map['medium'] = Variable<String>(
        $PropagationsTable.$convertermedium.toSql(medium.value),
      );
    }
    if (containerNote.present) {
      map['container_note'] = Variable<String>(containerNote.value);
    }
    if (stage.present) {
      map['stage'] = Variable<String>(
        $PropagationsTable.$converterstage.toSql(stage.value),
      );
    }
    if (startedAt.present) {
      map['started_at'] = Variable<DateTime>(startedAt.value);
    }
    if (waterRefreshIntervalDays.present) {
      map['water_refresh_interval_days'] = Variable<int>(
        waterRefreshIntervalDays.value,
      );
    }
    if (nextWaterRefreshAt.present) {
      map['next_water_refresh_at'] = Variable<DateTime>(
        nextWaterRefreshAt.value,
      );
    }
    if (photoPath.present) {
      map['photo_path'] = Variable<String>(photoPath.value);
    }
    if (notes.present) {
      map['notes'] = Variable<String>(notes.value);
    }
    return map;
  }

  @override
  String toString() {
    return (StringBuffer('PropagationsCompanion(')
          ..write('id: $id, ')
          ..write('parentPlantId: $parentPlantId, ')
          ..write('name: $name, ')
          ..write('speciesName: $speciesName, ')
          ..write('medium: $medium, ')
          ..write('containerNote: $containerNote, ')
          ..write('stage: $stage, ')
          ..write('startedAt: $startedAt, ')
          ..write('waterRefreshIntervalDays: $waterRefreshIntervalDays, ')
          ..write('nextWaterRefreshAt: $nextWaterRefreshAt, ')
          ..write('photoPath: $photoPath, ')
          ..write('notes: $notes')
          ..write(')'))
        .toString();
  }
}

class $WishlistItemsTable extends WishlistItems
    with TableInfo<$WishlistItemsTable, WishlistItem> {
  @override
  final GeneratedDatabase attachedDatabase;
  final String? _alias;
  $WishlistItemsTable(this.attachedDatabase, [this._alias]);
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
  static const VerificationMeta _speciesKeyMeta = const VerificationMeta(
    'speciesKey',
  );
  @override
  late final GeneratedColumn<String> speciesKey = GeneratedColumn<String>(
    'species_key',
    aliasedName,
    true,
    type: DriftSqlType.string,
    requiredDuringInsert: false,
  );
  static const VerificationMeta _commonNameMeta = const VerificationMeta(
    'commonName',
  );
  @override
  late final GeneratedColumn<String> commonName = GeneratedColumn<String>(
    'common_name',
    aliasedName,
    false,
    additionalChecks: GeneratedColumn.checkTextLength(
      minTextLength: 1,
      maxTextLength: 120,
    ),
    type: DriftSqlType.string,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _speciesNameMeta = const VerificationMeta(
    'speciesName',
  );
  @override
  late final GeneratedColumn<String> speciesName = GeneratedColumn<String>(
    'species_name',
    aliasedName,
    false,
    additionalChecks: GeneratedColumn.checkTextLength(
      minTextLength: 1,
      maxTextLength: 120,
    ),
    type: DriftSqlType.string,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _targetSpaceIdMeta = const VerificationMeta(
    'targetSpaceId',
  );
  @override
  late final GeneratedColumn<int> targetSpaceId = GeneratedColumn<int>(
    'target_space_id',
    aliasedName,
    true,
    type: DriftSqlType.int,
    requiredDuringInsert: false,
    defaultConstraints: GeneratedColumn.constraintIsAlways(
      'REFERENCES spaces (id) ON DELETE SET NULL',
    ),
  );
  static const VerificationMeta _notesMeta = const VerificationMeta('notes');
  @override
  late final GeneratedColumn<String> notes = GeneratedColumn<String>(
    'notes',
    aliasedName,
    true,
    type: DriftSqlType.string,
    requiredDuringInsert: false,
  );
  static const VerificationMeta _photoPathMeta = const VerificationMeta(
    'photoPath',
  );
  @override
  late final GeneratedColumn<String> photoPath = GeneratedColumn<String>(
    'photo_path',
    aliasedName,
    true,
    type: DriftSqlType.string,
    requiredDuringInsert: false,
  );
  static const VerificationMeta _priorityMeta = const VerificationMeta(
    'priority',
  );
  @override
  late final GeneratedColumn<int> priority = GeneratedColumn<int>(
    'priority',
    aliasedName,
    false,
    type: DriftSqlType.int,
    requiredDuringInsert: false,
    defaultValue: const Constant(2),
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
    requiredDuringInsert: false,
    defaultValue: currentDateAndTime,
  );
  @override
  List<GeneratedColumn> get $columns => [
    id,
    speciesKey,
    commonName,
    speciesName,
    targetSpaceId,
    notes,
    photoPath,
    priority,
    createdAt,
  ];
  @override
  String get aliasedName => _alias ?? actualTableName;
  @override
  String get actualTableName => $name;
  static const String $name = 'wishlist_items';
  @override
  VerificationContext validateIntegrity(
    Insertable<WishlistItem> instance, {
    bool isInserting = false,
  }) {
    final context = VerificationContext();
    final data = instance.toColumns(true);
    if (data.containsKey('id')) {
      context.handle(_idMeta, id.isAcceptableOrUnknown(data['id']!, _idMeta));
    }
    if (data.containsKey('species_key')) {
      context.handle(
        _speciesKeyMeta,
        speciesKey.isAcceptableOrUnknown(data['species_key']!, _speciesKeyMeta),
      );
    }
    if (data.containsKey('common_name')) {
      context.handle(
        _commonNameMeta,
        commonName.isAcceptableOrUnknown(data['common_name']!, _commonNameMeta),
      );
    } else if (isInserting) {
      context.missing(_commonNameMeta);
    }
    if (data.containsKey('species_name')) {
      context.handle(
        _speciesNameMeta,
        speciesName.isAcceptableOrUnknown(
          data['species_name']!,
          _speciesNameMeta,
        ),
      );
    } else if (isInserting) {
      context.missing(_speciesNameMeta);
    }
    if (data.containsKey('target_space_id')) {
      context.handle(
        _targetSpaceIdMeta,
        targetSpaceId.isAcceptableOrUnknown(
          data['target_space_id']!,
          _targetSpaceIdMeta,
        ),
      );
    }
    if (data.containsKey('notes')) {
      context.handle(
        _notesMeta,
        notes.isAcceptableOrUnknown(data['notes']!, _notesMeta),
      );
    }
    if (data.containsKey('photo_path')) {
      context.handle(
        _photoPathMeta,
        photoPath.isAcceptableOrUnknown(data['photo_path']!, _photoPathMeta),
      );
    }
    if (data.containsKey('priority')) {
      context.handle(
        _priorityMeta,
        priority.isAcceptableOrUnknown(data['priority']!, _priorityMeta),
      );
    }
    if (data.containsKey('created_at')) {
      context.handle(
        _createdAtMeta,
        createdAt.isAcceptableOrUnknown(data['created_at']!, _createdAtMeta),
      );
    }
    return context;
  }

  @override
  Set<GeneratedColumn> get $primaryKey => {id};
  @override
  WishlistItem map(Map<String, dynamic> data, {String? tablePrefix}) {
    final effectivePrefix = tablePrefix != null ? '$tablePrefix.' : '';
    return WishlistItem(
      id: attachedDatabase.typeMapping.read(
        DriftSqlType.int,
        data['${effectivePrefix}id'],
      )!,
      speciesKey: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}species_key'],
      ),
      commonName: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}common_name'],
      )!,
      speciesName: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}species_name'],
      )!,
      targetSpaceId: attachedDatabase.typeMapping.read(
        DriftSqlType.int,
        data['${effectivePrefix}target_space_id'],
      ),
      notes: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}notes'],
      ),
      photoPath: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}photo_path'],
      ),
      priority: attachedDatabase.typeMapping.read(
        DriftSqlType.int,
        data['${effectivePrefix}priority'],
      )!,
      createdAt: attachedDatabase.typeMapping.read(
        DriftSqlType.dateTime,
        data['${effectivePrefix}created_at'],
      )!,
    );
  }

  @override
  $WishlistItemsTable createAlias(String alias) {
    return $WishlistItemsTable(attachedDatabase, alias);
  }
}

class WishlistItem extends DataClass implements Insertable<WishlistItem> {
  final int id;
  final String? speciesKey;
  final String commonName;
  final String speciesName;
  final int? targetSpaceId;
  final String? notes;
  final String? photoPath;
  final int priority;
  final DateTime createdAt;
  const WishlistItem({
    required this.id,
    this.speciesKey,
    required this.commonName,
    required this.speciesName,
    this.targetSpaceId,
    this.notes,
    this.photoPath,
    required this.priority,
    required this.createdAt,
  });
  @override
  Map<String, Expression> toColumns(bool nullToAbsent) {
    final map = <String, Expression>{};
    map['id'] = Variable<int>(id);
    if (!nullToAbsent || speciesKey != null) {
      map['species_key'] = Variable<String>(speciesKey);
    }
    map['common_name'] = Variable<String>(commonName);
    map['species_name'] = Variable<String>(speciesName);
    if (!nullToAbsent || targetSpaceId != null) {
      map['target_space_id'] = Variable<int>(targetSpaceId);
    }
    if (!nullToAbsent || notes != null) {
      map['notes'] = Variable<String>(notes);
    }
    if (!nullToAbsent || photoPath != null) {
      map['photo_path'] = Variable<String>(photoPath);
    }
    map['priority'] = Variable<int>(priority);
    map['created_at'] = Variable<DateTime>(createdAt);
    return map;
  }

  WishlistItemsCompanion toCompanion(bool nullToAbsent) {
    return WishlistItemsCompanion(
      id: Value(id),
      speciesKey: speciesKey == null && nullToAbsent
          ? const Value.absent()
          : Value(speciesKey),
      commonName: Value(commonName),
      speciesName: Value(speciesName),
      targetSpaceId: targetSpaceId == null && nullToAbsent
          ? const Value.absent()
          : Value(targetSpaceId),
      notes: notes == null && nullToAbsent
          ? const Value.absent()
          : Value(notes),
      photoPath: photoPath == null && nullToAbsent
          ? const Value.absent()
          : Value(photoPath),
      priority: Value(priority),
      createdAt: Value(createdAt),
    );
  }

  factory WishlistItem.fromJson(
    Map<String, dynamic> json, {
    ValueSerializer? serializer,
  }) {
    serializer ??= driftRuntimeOptions.defaultSerializer;
    return WishlistItem(
      id: serializer.fromJson<int>(json['id']),
      speciesKey: serializer.fromJson<String?>(json['speciesKey']),
      commonName: serializer.fromJson<String>(json['commonName']),
      speciesName: serializer.fromJson<String>(json['speciesName']),
      targetSpaceId: serializer.fromJson<int?>(json['targetSpaceId']),
      notes: serializer.fromJson<String?>(json['notes']),
      photoPath: serializer.fromJson<String?>(json['photoPath']),
      priority: serializer.fromJson<int>(json['priority']),
      createdAt: serializer.fromJson<DateTime>(json['createdAt']),
    );
  }
  @override
  Map<String, dynamic> toJson({ValueSerializer? serializer}) {
    serializer ??= driftRuntimeOptions.defaultSerializer;
    return <String, dynamic>{
      'id': serializer.toJson<int>(id),
      'speciesKey': serializer.toJson<String?>(speciesKey),
      'commonName': serializer.toJson<String>(commonName),
      'speciesName': serializer.toJson<String>(speciesName),
      'targetSpaceId': serializer.toJson<int?>(targetSpaceId),
      'notes': serializer.toJson<String?>(notes),
      'photoPath': serializer.toJson<String?>(photoPath),
      'priority': serializer.toJson<int>(priority),
      'createdAt': serializer.toJson<DateTime>(createdAt),
    };
  }

  WishlistItem copyWith({
    int? id,
    Value<String?> speciesKey = const Value.absent(),
    String? commonName,
    String? speciesName,
    Value<int?> targetSpaceId = const Value.absent(),
    Value<String?> notes = const Value.absent(),
    Value<String?> photoPath = const Value.absent(),
    int? priority,
    DateTime? createdAt,
  }) => WishlistItem(
    id: id ?? this.id,
    speciesKey: speciesKey.present ? speciesKey.value : this.speciesKey,
    commonName: commonName ?? this.commonName,
    speciesName: speciesName ?? this.speciesName,
    targetSpaceId: targetSpaceId.present
        ? targetSpaceId.value
        : this.targetSpaceId,
    notes: notes.present ? notes.value : this.notes,
    photoPath: photoPath.present ? photoPath.value : this.photoPath,
    priority: priority ?? this.priority,
    createdAt: createdAt ?? this.createdAt,
  );
  WishlistItem copyWithCompanion(WishlistItemsCompanion data) {
    return WishlistItem(
      id: data.id.present ? data.id.value : this.id,
      speciesKey: data.speciesKey.present
          ? data.speciesKey.value
          : this.speciesKey,
      commonName: data.commonName.present
          ? data.commonName.value
          : this.commonName,
      speciesName: data.speciesName.present
          ? data.speciesName.value
          : this.speciesName,
      targetSpaceId: data.targetSpaceId.present
          ? data.targetSpaceId.value
          : this.targetSpaceId,
      notes: data.notes.present ? data.notes.value : this.notes,
      photoPath: data.photoPath.present ? data.photoPath.value : this.photoPath,
      priority: data.priority.present ? data.priority.value : this.priority,
      createdAt: data.createdAt.present ? data.createdAt.value : this.createdAt,
    );
  }

  @override
  String toString() {
    return (StringBuffer('WishlistItem(')
          ..write('id: $id, ')
          ..write('speciesKey: $speciesKey, ')
          ..write('commonName: $commonName, ')
          ..write('speciesName: $speciesName, ')
          ..write('targetSpaceId: $targetSpaceId, ')
          ..write('notes: $notes, ')
          ..write('photoPath: $photoPath, ')
          ..write('priority: $priority, ')
          ..write('createdAt: $createdAt')
          ..write(')'))
        .toString();
  }

  @override
  int get hashCode => Object.hash(
    id,
    speciesKey,
    commonName,
    speciesName,
    targetSpaceId,
    notes,
    photoPath,
    priority,
    createdAt,
  );
  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      (other is WishlistItem &&
          other.id == this.id &&
          other.speciesKey == this.speciesKey &&
          other.commonName == this.commonName &&
          other.speciesName == this.speciesName &&
          other.targetSpaceId == this.targetSpaceId &&
          other.notes == this.notes &&
          other.photoPath == this.photoPath &&
          other.priority == this.priority &&
          other.createdAt == this.createdAt);
}

class WishlistItemsCompanion extends UpdateCompanion<WishlistItem> {
  final Value<int> id;
  final Value<String?> speciesKey;
  final Value<String> commonName;
  final Value<String> speciesName;
  final Value<int?> targetSpaceId;
  final Value<String?> notes;
  final Value<String?> photoPath;
  final Value<int> priority;
  final Value<DateTime> createdAt;
  const WishlistItemsCompanion({
    this.id = const Value.absent(),
    this.speciesKey = const Value.absent(),
    this.commonName = const Value.absent(),
    this.speciesName = const Value.absent(),
    this.targetSpaceId = const Value.absent(),
    this.notes = const Value.absent(),
    this.photoPath = const Value.absent(),
    this.priority = const Value.absent(),
    this.createdAt = const Value.absent(),
  });
  WishlistItemsCompanion.insert({
    this.id = const Value.absent(),
    this.speciesKey = const Value.absent(),
    required String commonName,
    required String speciesName,
    this.targetSpaceId = const Value.absent(),
    this.notes = const Value.absent(),
    this.photoPath = const Value.absent(),
    this.priority = const Value.absent(),
    this.createdAt = const Value.absent(),
  }) : commonName = Value(commonName),
       speciesName = Value(speciesName);
  static Insertable<WishlistItem> custom({
    Expression<int>? id,
    Expression<String>? speciesKey,
    Expression<String>? commonName,
    Expression<String>? speciesName,
    Expression<int>? targetSpaceId,
    Expression<String>? notes,
    Expression<String>? photoPath,
    Expression<int>? priority,
    Expression<DateTime>? createdAt,
  }) {
    return RawValuesInsertable({
      if (id != null) 'id': id,
      if (speciesKey != null) 'species_key': speciesKey,
      if (commonName != null) 'common_name': commonName,
      if (speciesName != null) 'species_name': speciesName,
      if (targetSpaceId != null) 'target_space_id': targetSpaceId,
      if (notes != null) 'notes': notes,
      if (photoPath != null) 'photo_path': photoPath,
      if (priority != null) 'priority': priority,
      if (createdAt != null) 'created_at': createdAt,
    });
  }

  WishlistItemsCompanion copyWith({
    Value<int>? id,
    Value<String?>? speciesKey,
    Value<String>? commonName,
    Value<String>? speciesName,
    Value<int?>? targetSpaceId,
    Value<String?>? notes,
    Value<String?>? photoPath,
    Value<int>? priority,
    Value<DateTime>? createdAt,
  }) {
    return WishlistItemsCompanion(
      id: id ?? this.id,
      speciesKey: speciesKey ?? this.speciesKey,
      commonName: commonName ?? this.commonName,
      speciesName: speciesName ?? this.speciesName,
      targetSpaceId: targetSpaceId ?? this.targetSpaceId,
      notes: notes ?? this.notes,
      photoPath: photoPath ?? this.photoPath,
      priority: priority ?? this.priority,
      createdAt: createdAt ?? this.createdAt,
    );
  }

  @override
  Map<String, Expression> toColumns(bool nullToAbsent) {
    final map = <String, Expression>{};
    if (id.present) {
      map['id'] = Variable<int>(id.value);
    }
    if (speciesKey.present) {
      map['species_key'] = Variable<String>(speciesKey.value);
    }
    if (commonName.present) {
      map['common_name'] = Variable<String>(commonName.value);
    }
    if (speciesName.present) {
      map['species_name'] = Variable<String>(speciesName.value);
    }
    if (targetSpaceId.present) {
      map['target_space_id'] = Variable<int>(targetSpaceId.value);
    }
    if (notes.present) {
      map['notes'] = Variable<String>(notes.value);
    }
    if (photoPath.present) {
      map['photo_path'] = Variable<String>(photoPath.value);
    }
    if (priority.present) {
      map['priority'] = Variable<int>(priority.value);
    }
    if (createdAt.present) {
      map['created_at'] = Variable<DateTime>(createdAt.value);
    }
    return map;
  }

  @override
  String toString() {
    return (StringBuffer('WishlistItemsCompanion(')
          ..write('id: $id, ')
          ..write('speciesKey: $speciesKey, ')
          ..write('commonName: $commonName, ')
          ..write('speciesName: $speciesName, ')
          ..write('targetSpaceId: $targetSpaceId, ')
          ..write('notes: $notes, ')
          ..write('photoPath: $photoPath, ')
          ..write('priority: $priority, ')
          ..write('createdAt: $createdAt')
          ..write(')'))
        .toString();
  }
}

class $HealthDiagnosesTable extends HealthDiagnoses
    with TableInfo<$HealthDiagnosesTable, HealthDiagnose> {
  @override
  final GeneratedDatabase attachedDatabase;
  final String? _alias;
  $HealthDiagnosesTable(this.attachedDatabase, [this._alias]);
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
  static const VerificationMeta _plantIdMeta = const VerificationMeta(
    'plantId',
  );
  @override
  late final GeneratedColumn<int> plantId = GeneratedColumn<int>(
    'plant_id',
    aliasedName,
    false,
    type: DriftSqlType.int,
    requiredDuringInsert: true,
    defaultConstraints: GeneratedColumn.constraintIsAlways(
      'REFERENCES plants (id) ON DELETE CASCADE',
    ),
  );
  static const VerificationMeta _photoPathMeta = const VerificationMeta(
    'photoPath',
  );
  @override
  late final GeneratedColumn<String> photoPath = GeneratedColumn<String>(
    'photo_path',
    aliasedName,
    true,
    type: DriftSqlType.string,
    requiredDuringInsert: false,
  );
  static const VerificationMeta _symptomSummaryMeta = const VerificationMeta(
    'symptomSummary',
  );
  @override
  late final GeneratedColumn<String> symptomSummary = GeneratedColumn<String>(
    'symptom_summary',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: false,
    defaultValue: const Constant(''),
  );
  static const VerificationMeta _diagnosisTitleMeta = const VerificationMeta(
    'diagnosisTitle',
  );
  @override
  late final GeneratedColumn<String> diagnosisTitle = GeneratedColumn<String>(
    'diagnosis_title',
    aliasedName,
    false,
    additionalChecks: GeneratedColumn.checkTextLength(
      minTextLength: 1,
      maxTextLength: 160,
    ),
    type: DriftSqlType.string,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _causeCategoryMeta = const VerificationMeta(
    'causeCategory',
  );
  @override
  late final GeneratedColumn<String> causeCategory = GeneratedColumn<String>(
    'cause_category',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: false,
    defaultValue: const Constant('environmental'),
  );
  static const VerificationMeta _severityMeta = const VerificationMeta(
    'severity',
  );
  @override
  late final GeneratedColumn<String> severity = GeneratedColumn<String>(
    'severity',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: false,
    defaultValue: const Constant('moderate'),
  );
  static const VerificationMeta _treatmentPlanMeta = const VerificationMeta(
    'treatmentPlan',
  );
  @override
  late final GeneratedColumn<String> treatmentPlan = GeneratedColumn<String>(
    'treatment_plan',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: false,
    defaultValue: const Constant(''),
  );
  @override
  late final GeneratedColumnWithTypeConverter<HealthDiagnosisStatus, String>
  status =
      GeneratedColumn<String>(
        'status',
        aliasedName,
        false,
        type: DriftSqlType.string,
        requiredDuringInsert: false,
        clientDefault: () => HealthDiagnosisStatus.active.name,
      ).withConverter<HealthDiagnosisStatus>(
        $HealthDiagnosesTable.$converterstatus,
      );
  static const VerificationMeta _diagnosedAtMeta = const VerificationMeta(
    'diagnosedAt',
  );
  @override
  late final GeneratedColumn<DateTime> diagnosedAt = GeneratedColumn<DateTime>(
    'diagnosed_at',
    aliasedName,
    false,
    type: DriftSqlType.dateTime,
    requiredDuringInsert: false,
    defaultValue: currentDateAndTime,
  );
  static const VerificationMeta _resolvedAtMeta = const VerificationMeta(
    'resolvedAt',
  );
  @override
  late final GeneratedColumn<DateTime> resolvedAt = GeneratedColumn<DateTime>(
    'resolved_at',
    aliasedName,
    true,
    type: DriftSqlType.dateTime,
    requiredDuringInsert: false,
  );
  @override
  List<GeneratedColumn> get $columns => [
    id,
    plantId,
    photoPath,
    symptomSummary,
    diagnosisTitle,
    causeCategory,
    severity,
    treatmentPlan,
    status,
    diagnosedAt,
    resolvedAt,
  ];
  @override
  String get aliasedName => _alias ?? actualTableName;
  @override
  String get actualTableName => $name;
  static const String $name = 'health_diagnoses';
  @override
  VerificationContext validateIntegrity(
    Insertable<HealthDiagnose> instance, {
    bool isInserting = false,
  }) {
    final context = VerificationContext();
    final data = instance.toColumns(true);
    if (data.containsKey('id')) {
      context.handle(_idMeta, id.isAcceptableOrUnknown(data['id']!, _idMeta));
    }
    if (data.containsKey('plant_id')) {
      context.handle(
        _plantIdMeta,
        plantId.isAcceptableOrUnknown(data['plant_id']!, _plantIdMeta),
      );
    } else if (isInserting) {
      context.missing(_plantIdMeta);
    }
    if (data.containsKey('photo_path')) {
      context.handle(
        _photoPathMeta,
        photoPath.isAcceptableOrUnknown(data['photo_path']!, _photoPathMeta),
      );
    }
    if (data.containsKey('symptom_summary')) {
      context.handle(
        _symptomSummaryMeta,
        symptomSummary.isAcceptableOrUnknown(
          data['symptom_summary']!,
          _symptomSummaryMeta,
        ),
      );
    }
    if (data.containsKey('diagnosis_title')) {
      context.handle(
        _diagnosisTitleMeta,
        diagnosisTitle.isAcceptableOrUnknown(
          data['diagnosis_title']!,
          _diagnosisTitleMeta,
        ),
      );
    } else if (isInserting) {
      context.missing(_diagnosisTitleMeta);
    }
    if (data.containsKey('cause_category')) {
      context.handle(
        _causeCategoryMeta,
        causeCategory.isAcceptableOrUnknown(
          data['cause_category']!,
          _causeCategoryMeta,
        ),
      );
    }
    if (data.containsKey('severity')) {
      context.handle(
        _severityMeta,
        severity.isAcceptableOrUnknown(data['severity']!, _severityMeta),
      );
    }
    if (data.containsKey('treatment_plan')) {
      context.handle(
        _treatmentPlanMeta,
        treatmentPlan.isAcceptableOrUnknown(
          data['treatment_plan']!,
          _treatmentPlanMeta,
        ),
      );
    }
    if (data.containsKey('diagnosed_at')) {
      context.handle(
        _diagnosedAtMeta,
        diagnosedAt.isAcceptableOrUnknown(
          data['diagnosed_at']!,
          _diagnosedAtMeta,
        ),
      );
    }
    if (data.containsKey('resolved_at')) {
      context.handle(
        _resolvedAtMeta,
        resolvedAt.isAcceptableOrUnknown(data['resolved_at']!, _resolvedAtMeta),
      );
    }
    return context;
  }

  @override
  Set<GeneratedColumn> get $primaryKey => {id};
  @override
  HealthDiagnose map(Map<String, dynamic> data, {String? tablePrefix}) {
    final effectivePrefix = tablePrefix != null ? '$tablePrefix.' : '';
    return HealthDiagnose(
      id: attachedDatabase.typeMapping.read(
        DriftSqlType.int,
        data['${effectivePrefix}id'],
      )!,
      plantId: attachedDatabase.typeMapping.read(
        DriftSqlType.int,
        data['${effectivePrefix}plant_id'],
      )!,
      photoPath: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}photo_path'],
      ),
      symptomSummary: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}symptom_summary'],
      )!,
      diagnosisTitle: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}diagnosis_title'],
      )!,
      causeCategory: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}cause_category'],
      )!,
      severity: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}severity'],
      )!,
      treatmentPlan: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}treatment_plan'],
      )!,
      status: $HealthDiagnosesTable.$converterstatus.fromSql(
        attachedDatabase.typeMapping.read(
          DriftSqlType.string,
          data['${effectivePrefix}status'],
        )!,
      ),
      diagnosedAt: attachedDatabase.typeMapping.read(
        DriftSqlType.dateTime,
        data['${effectivePrefix}diagnosed_at'],
      )!,
      resolvedAt: attachedDatabase.typeMapping.read(
        DriftSqlType.dateTime,
        data['${effectivePrefix}resolved_at'],
      ),
    );
  }

  @override
  $HealthDiagnosesTable createAlias(String alias) {
    return $HealthDiagnosesTable(attachedDatabase, alias);
  }

  static JsonTypeConverter2<HealthDiagnosisStatus, String, String>
  $converterstatus = const EnumNameConverter<HealthDiagnosisStatus>(
    HealthDiagnosisStatus.values,
  );
}

class HealthDiagnose extends DataClass implements Insertable<HealthDiagnose> {
  final int id;
  final int plantId;
  final String? photoPath;
  final String symptomSummary;
  final String diagnosisTitle;
  final String causeCategory;
  final String severity;
  final String treatmentPlan;
  final HealthDiagnosisStatus status;
  final DateTime diagnosedAt;
  final DateTime? resolvedAt;
  const HealthDiagnose({
    required this.id,
    required this.plantId,
    this.photoPath,
    required this.symptomSummary,
    required this.diagnosisTitle,
    required this.causeCategory,
    required this.severity,
    required this.treatmentPlan,
    required this.status,
    required this.diagnosedAt,
    this.resolvedAt,
  });
  @override
  Map<String, Expression> toColumns(bool nullToAbsent) {
    final map = <String, Expression>{};
    map['id'] = Variable<int>(id);
    map['plant_id'] = Variable<int>(plantId);
    if (!nullToAbsent || photoPath != null) {
      map['photo_path'] = Variable<String>(photoPath);
    }
    map['symptom_summary'] = Variable<String>(symptomSummary);
    map['diagnosis_title'] = Variable<String>(diagnosisTitle);
    map['cause_category'] = Variable<String>(causeCategory);
    map['severity'] = Variable<String>(severity);
    map['treatment_plan'] = Variable<String>(treatmentPlan);
    {
      map['status'] = Variable<String>(
        $HealthDiagnosesTable.$converterstatus.toSql(status),
      );
    }
    map['diagnosed_at'] = Variable<DateTime>(diagnosedAt);
    if (!nullToAbsent || resolvedAt != null) {
      map['resolved_at'] = Variable<DateTime>(resolvedAt);
    }
    return map;
  }

  HealthDiagnosesCompanion toCompanion(bool nullToAbsent) {
    return HealthDiagnosesCompanion(
      id: Value(id),
      plantId: Value(plantId),
      photoPath: photoPath == null && nullToAbsent
          ? const Value.absent()
          : Value(photoPath),
      symptomSummary: Value(symptomSummary),
      diagnosisTitle: Value(diagnosisTitle),
      causeCategory: Value(causeCategory),
      severity: Value(severity),
      treatmentPlan: Value(treatmentPlan),
      status: Value(status),
      diagnosedAt: Value(diagnosedAt),
      resolvedAt: resolvedAt == null && nullToAbsent
          ? const Value.absent()
          : Value(resolvedAt),
    );
  }

  factory HealthDiagnose.fromJson(
    Map<String, dynamic> json, {
    ValueSerializer? serializer,
  }) {
    serializer ??= driftRuntimeOptions.defaultSerializer;
    return HealthDiagnose(
      id: serializer.fromJson<int>(json['id']),
      plantId: serializer.fromJson<int>(json['plantId']),
      photoPath: serializer.fromJson<String?>(json['photoPath']),
      symptomSummary: serializer.fromJson<String>(json['symptomSummary']),
      diagnosisTitle: serializer.fromJson<String>(json['diagnosisTitle']),
      causeCategory: serializer.fromJson<String>(json['causeCategory']),
      severity: serializer.fromJson<String>(json['severity']),
      treatmentPlan: serializer.fromJson<String>(json['treatmentPlan']),
      status: $HealthDiagnosesTable.$converterstatus.fromJson(
        serializer.fromJson<String>(json['status']),
      ),
      diagnosedAt: serializer.fromJson<DateTime>(json['diagnosedAt']),
      resolvedAt: serializer.fromJson<DateTime?>(json['resolvedAt']),
    );
  }
  @override
  Map<String, dynamic> toJson({ValueSerializer? serializer}) {
    serializer ??= driftRuntimeOptions.defaultSerializer;
    return <String, dynamic>{
      'id': serializer.toJson<int>(id),
      'plantId': serializer.toJson<int>(plantId),
      'photoPath': serializer.toJson<String?>(photoPath),
      'symptomSummary': serializer.toJson<String>(symptomSummary),
      'diagnosisTitle': serializer.toJson<String>(diagnosisTitle),
      'causeCategory': serializer.toJson<String>(causeCategory),
      'severity': serializer.toJson<String>(severity),
      'treatmentPlan': serializer.toJson<String>(treatmentPlan),
      'status': serializer.toJson<String>(
        $HealthDiagnosesTable.$converterstatus.toJson(status),
      ),
      'diagnosedAt': serializer.toJson<DateTime>(diagnosedAt),
      'resolvedAt': serializer.toJson<DateTime?>(resolvedAt),
    };
  }

  HealthDiagnose copyWith({
    int? id,
    int? plantId,
    Value<String?> photoPath = const Value.absent(),
    String? symptomSummary,
    String? diagnosisTitle,
    String? causeCategory,
    String? severity,
    String? treatmentPlan,
    HealthDiagnosisStatus? status,
    DateTime? diagnosedAt,
    Value<DateTime?> resolvedAt = const Value.absent(),
  }) => HealthDiagnose(
    id: id ?? this.id,
    plantId: plantId ?? this.plantId,
    photoPath: photoPath.present ? photoPath.value : this.photoPath,
    symptomSummary: symptomSummary ?? this.symptomSummary,
    diagnosisTitle: diagnosisTitle ?? this.diagnosisTitle,
    causeCategory: causeCategory ?? this.causeCategory,
    severity: severity ?? this.severity,
    treatmentPlan: treatmentPlan ?? this.treatmentPlan,
    status: status ?? this.status,
    diagnosedAt: diagnosedAt ?? this.diagnosedAt,
    resolvedAt: resolvedAt.present ? resolvedAt.value : this.resolvedAt,
  );
  HealthDiagnose copyWithCompanion(HealthDiagnosesCompanion data) {
    return HealthDiagnose(
      id: data.id.present ? data.id.value : this.id,
      plantId: data.plantId.present ? data.plantId.value : this.plantId,
      photoPath: data.photoPath.present ? data.photoPath.value : this.photoPath,
      symptomSummary: data.symptomSummary.present
          ? data.symptomSummary.value
          : this.symptomSummary,
      diagnosisTitle: data.diagnosisTitle.present
          ? data.diagnosisTitle.value
          : this.diagnosisTitle,
      causeCategory: data.causeCategory.present
          ? data.causeCategory.value
          : this.causeCategory,
      severity: data.severity.present ? data.severity.value : this.severity,
      treatmentPlan: data.treatmentPlan.present
          ? data.treatmentPlan.value
          : this.treatmentPlan,
      status: data.status.present ? data.status.value : this.status,
      diagnosedAt: data.diagnosedAt.present
          ? data.diagnosedAt.value
          : this.diagnosedAt,
      resolvedAt: data.resolvedAt.present
          ? data.resolvedAt.value
          : this.resolvedAt,
    );
  }

  @override
  String toString() {
    return (StringBuffer('HealthDiagnose(')
          ..write('id: $id, ')
          ..write('plantId: $plantId, ')
          ..write('photoPath: $photoPath, ')
          ..write('symptomSummary: $symptomSummary, ')
          ..write('diagnosisTitle: $diagnosisTitle, ')
          ..write('causeCategory: $causeCategory, ')
          ..write('severity: $severity, ')
          ..write('treatmentPlan: $treatmentPlan, ')
          ..write('status: $status, ')
          ..write('diagnosedAt: $diagnosedAt, ')
          ..write('resolvedAt: $resolvedAt')
          ..write(')'))
        .toString();
  }

  @override
  int get hashCode => Object.hash(
    id,
    plantId,
    photoPath,
    symptomSummary,
    diagnosisTitle,
    causeCategory,
    severity,
    treatmentPlan,
    status,
    diagnosedAt,
    resolvedAt,
  );
  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      (other is HealthDiagnose &&
          other.id == this.id &&
          other.plantId == this.plantId &&
          other.photoPath == this.photoPath &&
          other.symptomSummary == this.symptomSummary &&
          other.diagnosisTitle == this.diagnosisTitle &&
          other.causeCategory == this.causeCategory &&
          other.severity == this.severity &&
          other.treatmentPlan == this.treatmentPlan &&
          other.status == this.status &&
          other.diagnosedAt == this.diagnosedAt &&
          other.resolvedAt == this.resolvedAt);
}

class HealthDiagnosesCompanion extends UpdateCompanion<HealthDiagnose> {
  final Value<int> id;
  final Value<int> plantId;
  final Value<String?> photoPath;
  final Value<String> symptomSummary;
  final Value<String> diagnosisTitle;
  final Value<String> causeCategory;
  final Value<String> severity;
  final Value<String> treatmentPlan;
  final Value<HealthDiagnosisStatus> status;
  final Value<DateTime> diagnosedAt;
  final Value<DateTime?> resolvedAt;
  const HealthDiagnosesCompanion({
    this.id = const Value.absent(),
    this.plantId = const Value.absent(),
    this.photoPath = const Value.absent(),
    this.symptomSummary = const Value.absent(),
    this.diagnosisTitle = const Value.absent(),
    this.causeCategory = const Value.absent(),
    this.severity = const Value.absent(),
    this.treatmentPlan = const Value.absent(),
    this.status = const Value.absent(),
    this.diagnosedAt = const Value.absent(),
    this.resolvedAt = const Value.absent(),
  });
  HealthDiagnosesCompanion.insert({
    this.id = const Value.absent(),
    required int plantId,
    this.photoPath = const Value.absent(),
    this.symptomSummary = const Value.absent(),
    required String diagnosisTitle,
    this.causeCategory = const Value.absent(),
    this.severity = const Value.absent(),
    this.treatmentPlan = const Value.absent(),
    this.status = const Value.absent(),
    this.diagnosedAt = const Value.absent(),
    this.resolvedAt = const Value.absent(),
  }) : plantId = Value(plantId),
       diagnosisTitle = Value(diagnosisTitle);
  static Insertable<HealthDiagnose> custom({
    Expression<int>? id,
    Expression<int>? plantId,
    Expression<String>? photoPath,
    Expression<String>? symptomSummary,
    Expression<String>? diagnosisTitle,
    Expression<String>? causeCategory,
    Expression<String>? severity,
    Expression<String>? treatmentPlan,
    Expression<String>? status,
    Expression<DateTime>? diagnosedAt,
    Expression<DateTime>? resolvedAt,
  }) {
    return RawValuesInsertable({
      if (id != null) 'id': id,
      if (plantId != null) 'plant_id': plantId,
      if (photoPath != null) 'photo_path': photoPath,
      if (symptomSummary != null) 'symptom_summary': symptomSummary,
      if (diagnosisTitle != null) 'diagnosis_title': diagnosisTitle,
      if (causeCategory != null) 'cause_category': causeCategory,
      if (severity != null) 'severity': severity,
      if (treatmentPlan != null) 'treatment_plan': treatmentPlan,
      if (status != null) 'status': status,
      if (diagnosedAt != null) 'diagnosed_at': diagnosedAt,
      if (resolvedAt != null) 'resolved_at': resolvedAt,
    });
  }

  HealthDiagnosesCompanion copyWith({
    Value<int>? id,
    Value<int>? plantId,
    Value<String?>? photoPath,
    Value<String>? symptomSummary,
    Value<String>? diagnosisTitle,
    Value<String>? causeCategory,
    Value<String>? severity,
    Value<String>? treatmentPlan,
    Value<HealthDiagnosisStatus>? status,
    Value<DateTime>? diagnosedAt,
    Value<DateTime?>? resolvedAt,
  }) {
    return HealthDiagnosesCompanion(
      id: id ?? this.id,
      plantId: plantId ?? this.plantId,
      photoPath: photoPath ?? this.photoPath,
      symptomSummary: symptomSummary ?? this.symptomSummary,
      diagnosisTitle: diagnosisTitle ?? this.diagnosisTitle,
      causeCategory: causeCategory ?? this.causeCategory,
      severity: severity ?? this.severity,
      treatmentPlan: treatmentPlan ?? this.treatmentPlan,
      status: status ?? this.status,
      diagnosedAt: diagnosedAt ?? this.diagnosedAt,
      resolvedAt: resolvedAt ?? this.resolvedAt,
    );
  }

  @override
  Map<String, Expression> toColumns(bool nullToAbsent) {
    final map = <String, Expression>{};
    if (id.present) {
      map['id'] = Variable<int>(id.value);
    }
    if (plantId.present) {
      map['plant_id'] = Variable<int>(plantId.value);
    }
    if (photoPath.present) {
      map['photo_path'] = Variable<String>(photoPath.value);
    }
    if (symptomSummary.present) {
      map['symptom_summary'] = Variable<String>(symptomSummary.value);
    }
    if (diagnosisTitle.present) {
      map['diagnosis_title'] = Variable<String>(diagnosisTitle.value);
    }
    if (causeCategory.present) {
      map['cause_category'] = Variable<String>(causeCategory.value);
    }
    if (severity.present) {
      map['severity'] = Variable<String>(severity.value);
    }
    if (treatmentPlan.present) {
      map['treatment_plan'] = Variable<String>(treatmentPlan.value);
    }
    if (status.present) {
      map['status'] = Variable<String>(
        $HealthDiagnosesTable.$converterstatus.toSql(status.value),
      );
    }
    if (diagnosedAt.present) {
      map['diagnosed_at'] = Variable<DateTime>(diagnosedAt.value);
    }
    if (resolvedAt.present) {
      map['resolved_at'] = Variable<DateTime>(resolvedAt.value);
    }
    return map;
  }

  @override
  String toString() {
    return (StringBuffer('HealthDiagnosesCompanion(')
          ..write('id: $id, ')
          ..write('plantId: $plantId, ')
          ..write('photoPath: $photoPath, ')
          ..write('symptomSummary: $symptomSummary, ')
          ..write('diagnosisTitle: $diagnosisTitle, ')
          ..write('causeCategory: $causeCategory, ')
          ..write('severity: $severity, ')
          ..write('treatmentPlan: $treatmentPlan, ')
          ..write('status: $status, ')
          ..write('diagnosedAt: $diagnosedAt, ')
          ..write('resolvedAt: $resolvedAt')
          ..write(')'))
        .toString();
  }
}

abstract class _$AppDatabase extends GeneratedDatabase {
  _$AppDatabase(QueryExecutor e) : super(e);
  $AppDatabaseManager get managers => $AppDatabaseManager(this);
  late final $SpacesTable spaces = $SpacesTable(this);
  late final $SoilMixesTable soilMixes = $SoilMixesTable(this);
  late final $SoilMixIngredientsTable soilMixIngredients =
      $SoilMixIngredientsTable(this);
  late final $FertilizersTable fertilizers = $FertilizersTable(this);
  late final $PlantsTable plants = $PlantsTable(this);
  late final $CareSchedulesTable careSchedules = $CareSchedulesTable(this);
  late final $CareLogsTable careLogs = $CareLogsTable(this);
  late final $GrowthPhotosTable growthPhotos = $GrowthPhotosTable(this);
  late final $PropagationsTable propagations = $PropagationsTable(this);
  late final $WishlistItemsTable wishlistItems = $WishlistItemsTable(this);
  late final $HealthDiagnosesTable healthDiagnoses = $HealthDiagnosesTable(
    this,
  );
  late final SpacesDao spacesDao = SpacesDao(this as AppDatabase);
  late final PlantsDao plantsDao = PlantsDao(this as AppDatabase);
  late final CareDao careDao = CareDao(this as AppDatabase);
  late final RecipesDao recipesDao = RecipesDao(this as AppDatabase);
  late final PropagationsDao propagationsDao = PropagationsDao(
    this as AppDatabase,
  );
  late final WishlistDao wishlistDao = WishlistDao(this as AppDatabase);
  late final HealthDiagnosesDao healthDiagnosesDao = HealthDiagnosesDao(
    this as AppDatabase,
  );
  @override
  Iterable<TableInfo<Table, Object?>> get allTables =>
      allSchemaEntities.whereType<TableInfo<Table, Object?>>();
  @override
  List<DatabaseSchemaEntity> get allSchemaEntities => [
    spaces,
    soilMixes,
    soilMixIngredients,
    fertilizers,
    plants,
    careSchedules,
    careLogs,
    growthPhotos,
    propagations,
    wishlistItems,
    healthDiagnoses,
  ];
  @override
  StreamQueryUpdateRules get streamUpdateRules => const StreamQueryUpdateRules([
    WritePropagation(
      on: TableUpdateQuery.onTableName(
        'soil_mixes',
        limitUpdateKind: UpdateKind.delete,
      ),
      result: [TableUpdate('soil_mix_ingredients', kind: UpdateKind.delete)],
    ),
    WritePropagation(
      on: TableUpdateQuery.onTableName(
        'soil_mixes',
        limitUpdateKind: UpdateKind.delete,
      ),
      result: [TableUpdate('plants', kind: UpdateKind.update)],
    ),
    WritePropagation(
      on: TableUpdateQuery.onTableName(
        'plants',
        limitUpdateKind: UpdateKind.delete,
      ),
      result: [TableUpdate('care_schedules', kind: UpdateKind.delete)],
    ),
    WritePropagation(
      on: TableUpdateQuery.onTableName(
        'fertilizers',
        limitUpdateKind: UpdateKind.delete,
      ),
      result: [TableUpdate('care_schedules', kind: UpdateKind.update)],
    ),
    WritePropagation(
      on: TableUpdateQuery.onTableName(
        'plants',
        limitUpdateKind: UpdateKind.delete,
      ),
      result: [TableUpdate('care_logs', kind: UpdateKind.delete)],
    ),
    WritePropagation(
      on: TableUpdateQuery.onTableName(
        'care_schedules',
        limitUpdateKind: UpdateKind.delete,
      ),
      result: [TableUpdate('care_logs', kind: UpdateKind.update)],
    ),
    WritePropagation(
      on: TableUpdateQuery.onTableName(
        'fertilizers',
        limitUpdateKind: UpdateKind.delete,
      ),
      result: [TableUpdate('care_logs', kind: UpdateKind.update)],
    ),
    WritePropagation(
      on: TableUpdateQuery.onTableName(
        'plants',
        limitUpdateKind: UpdateKind.delete,
      ),
      result: [TableUpdate('growth_photos', kind: UpdateKind.delete)],
    ),
    WritePropagation(
      on: TableUpdateQuery.onTableName(
        'plants',
        limitUpdateKind: UpdateKind.delete,
      ),
      result: [TableUpdate('propagations', kind: UpdateKind.update)],
    ),
    WritePropagation(
      on: TableUpdateQuery.onTableName(
        'spaces',
        limitUpdateKind: UpdateKind.delete,
      ),
      result: [TableUpdate('wishlist_items', kind: UpdateKind.update)],
    ),
    WritePropagation(
      on: TableUpdateQuery.onTableName(
        'plants',
        limitUpdateKind: UpdateKind.delete,
      ),
      result: [TableUpdate('health_diagnoses', kind: UpdateKind.delete)],
    ),
  ]);
}

typedef $$SpacesTableCreateCompanionBuilder = SpacesCompanion Function({
  Value<int> id,
  required String name,
  required LightLevel lightLevel,
  Value<String> airflowNote,
  Value<int?> measuredLux,
  Value<int> sortOrder,
  Value<DateTime> createdAt,
});
typedef $$SpacesTableUpdateCompanionBuilder = SpacesCompanion Function({
  Value<int> id,
  Value<String> name,
  Value<LightLevel> lightLevel,
  Value<String> airflowNote,
  Value<int?> measuredLux,
  Value<int> sortOrder,
  Value<DateTime> createdAt,
});

final class $$SpacesTableReferences
    extends BaseReferences<_$AppDatabase, $SpacesTable, Space> {
  $$SpacesTableReferences(super.$_db, super.$_table, super.$_typedResult);

  static MultiTypedResultKey<$PlantsTable, List<Plant>> _plantsRefsTable(
    _$AppDatabase db,
  ) => MultiTypedResultKey.fromTable(
    db.plants,
    aliasName: 'spaces__id__plants__space_id',
  );

  $$PlantsTableProcessedTableManager get plantsRefs {
    final manager = $$PlantsTableTableManager(
      $_db,
      $_db.plants,
    ).filter((f) => f.spaceId.id.sqlEquals($_itemColumn<int>('id')!));

    final cache = $_typedResult.readTableOrNull(_plantsRefsTable($_db));
    return ProcessedTableManager(
      manager.$state.copyWith(prefetchedData: cache),
    );
  }

  static MultiTypedResultKey<$WishlistItemsTable, List<WishlistItem>>
  _wishlistItemsRefsTable(_$AppDatabase db) => MultiTypedResultKey.fromTable(
    db.wishlistItems,
    aliasName: 'spaces__id__wishlist_items__target_space_id',
  );

  $$WishlistItemsTableProcessedTableManager get wishlistItemsRefs {
    final manager = $$WishlistItemsTableTableManager(
      $_db,
      $_db.wishlistItems,
    ).filter((f) => f.targetSpaceId.id.sqlEquals($_itemColumn<int>('id')!));

    final cache = $_typedResult.readTableOrNull(_wishlistItemsRefsTable($_db));
    return ProcessedTableManager(
      manager.$state.copyWith(prefetchedData: cache),
    );
  }
}

class $$SpacesTableFilterComposer
    extends Composer<_$AppDatabase, $SpacesTable> {
  $$SpacesTableFilterComposer({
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

  ColumnWithTypeConverterFilters<LightLevel, LightLevel, String>
  get lightLevel => $composableBuilder(
    column: $table.lightLevel,
    builder: (column) => ColumnWithTypeConverterFilters(column),
  );

  ColumnFilters<String> get airflowNote => $composableBuilder(
    column: $table.airflowNote,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<int> get measuredLux => $composableBuilder(
    column: $table.measuredLux,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<int> get sortOrder => $composableBuilder(
    column: $table.sortOrder,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<DateTime> get createdAt => $composableBuilder(
    column: $table.createdAt,
    builder: (column) => ColumnFilters(column),
  );

  Expression<bool> plantsRefs(
    Expression<bool> Function($$PlantsTableFilterComposer f) f,
  ) {
    final $$PlantsTableFilterComposer composer = $composerBuilder(
      composer: this,
      getCurrentColumn: (t) => t.id,
      referencedTable: $db.plants,
      getReferencedColumn: (t) => t.spaceId,
      builder:
          (
            joinBuilder, {
            $addJoinBuilderToRootComposer,
            $removeJoinBuilderFromRootComposer,
          }) => $$PlantsTableFilterComposer(
            $db: $db,
            $table: $db.plants,
            $addJoinBuilderToRootComposer: $addJoinBuilderToRootComposer,
            joinBuilder: joinBuilder,
            $removeJoinBuilderFromRootComposer:
                $removeJoinBuilderFromRootComposer,
          ),
    );
    return f(composer);
  }

  Expression<bool> wishlistItemsRefs(
    Expression<bool> Function($$WishlistItemsTableFilterComposer f) f,
  ) {
    final $$WishlistItemsTableFilterComposer composer = $composerBuilder(
      composer: this,
      getCurrentColumn: (t) => t.id,
      referencedTable: $db.wishlistItems,
      getReferencedColumn: (t) => t.targetSpaceId,
      builder:
          (
            joinBuilder, {
            $addJoinBuilderToRootComposer,
            $removeJoinBuilderFromRootComposer,
          }) => $$WishlistItemsTableFilterComposer(
            $db: $db,
            $table: $db.wishlistItems,
            $addJoinBuilderToRootComposer: $addJoinBuilderToRootComposer,
            joinBuilder: joinBuilder,
            $removeJoinBuilderFromRootComposer:
                $removeJoinBuilderFromRootComposer,
          ),
    );
    return f(composer);
  }
}

class $$SpacesTableOrderingComposer
    extends Composer<_$AppDatabase, $SpacesTable> {
  $$SpacesTableOrderingComposer({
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

  ColumnOrderings<String> get lightLevel => $composableBuilder(
    column: $table.lightLevel,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get airflowNote => $composableBuilder(
    column: $table.airflowNote,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<int> get measuredLux => $composableBuilder(
    column: $table.measuredLux,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<int> get sortOrder => $composableBuilder(
    column: $table.sortOrder,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<DateTime> get createdAt => $composableBuilder(
    column: $table.createdAt,
    builder: (column) => ColumnOrderings(column),
  );
}

class $$SpacesTableAnnotationComposer
    extends Composer<_$AppDatabase, $SpacesTable> {
  $$SpacesTableAnnotationComposer({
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

  GeneratedColumnWithTypeConverter<LightLevel, String> get lightLevel =>
      $composableBuilder(
        column: $table.lightLevel,
        builder: (column) => column,
      );

  GeneratedColumn<String> get airflowNote => $composableBuilder(
    column: $table.airflowNote,
    builder: (column) => column,
  );

  GeneratedColumn<int> get measuredLux => $composableBuilder(
    column: $table.measuredLux,
    builder: (column) => column,
  );

  GeneratedColumn<int> get sortOrder =>
      $composableBuilder(column: $table.sortOrder, builder: (column) => column);

  GeneratedColumn<DateTime> get createdAt =>
      $composableBuilder(column: $table.createdAt, builder: (column) => column);

  Expression<T> plantsRefs<T extends Object>(
    Expression<T> Function($$PlantsTableAnnotationComposer a) f,
  ) {
    final $$PlantsTableAnnotationComposer composer = $composerBuilder(
      composer: this,
      getCurrentColumn: (t) => t.id,
      referencedTable: $db.plants,
      getReferencedColumn: (t) => t.spaceId,
      builder:
          (
            joinBuilder, {
            $addJoinBuilderToRootComposer,
            $removeJoinBuilderFromRootComposer,
          }) => $$PlantsTableAnnotationComposer(
            $db: $db,
            $table: $db.plants,
            $addJoinBuilderToRootComposer: $addJoinBuilderToRootComposer,
            joinBuilder: joinBuilder,
            $removeJoinBuilderFromRootComposer:
                $removeJoinBuilderFromRootComposer,
          ),
    );
    return f(composer);
  }

  Expression<T> wishlistItemsRefs<T extends Object>(
    Expression<T> Function($$WishlistItemsTableAnnotationComposer a) f,
  ) {
    final $$WishlistItemsTableAnnotationComposer composer = $composerBuilder(
      composer: this,
      getCurrentColumn: (t) => t.id,
      referencedTable: $db.wishlistItems,
      getReferencedColumn: (t) => t.targetSpaceId,
      builder:
          (
            joinBuilder, {
            $addJoinBuilderToRootComposer,
            $removeJoinBuilderFromRootComposer,
          }) => $$WishlistItemsTableAnnotationComposer(
            $db: $db,
            $table: $db.wishlistItems,
            $addJoinBuilderToRootComposer: $addJoinBuilderToRootComposer,
            joinBuilder: joinBuilder,
            $removeJoinBuilderFromRootComposer:
                $removeJoinBuilderFromRootComposer,
          ),
    );
    return f(composer);
  }
}

class $$SpacesTableTableManager
    extends
        RootTableManager<
          _$AppDatabase,
          $SpacesTable,
          Space,
          $$SpacesTableFilterComposer,
          $$SpacesTableOrderingComposer,
          $$SpacesTableAnnotationComposer,
          $$SpacesTableCreateCompanionBuilder,
          $$SpacesTableUpdateCompanionBuilder,
          (Space, $$SpacesTableReferences),
          Space,
          PrefetchHooks Function({bool plantsRefs, bool wishlistItemsRefs})
        > {
  $$SpacesTableTableManager(_$AppDatabase db, $SpacesTable table)
    : super(
        TableManagerState(
          db: db,
          table: table,
          createFilteringComposer: () =>
              $$SpacesTableFilterComposer($db: db, $table: table),
          createOrderingComposer: () =>
              $$SpacesTableOrderingComposer($db: db, $table: table),
          createComputedFieldComposer: () =>
              $$SpacesTableAnnotationComposer($db: db, $table: table),
          updateCompanionCallback:
              ({
                Value<int> id = const Value.absent(),
                Value<String> name = const Value.absent(),
                Value<LightLevel> lightLevel = const Value.absent(),
                Value<String> airflowNote = const Value.absent(),
                Value<int?> measuredLux = const Value.absent(),
                Value<int> sortOrder = const Value.absent(),
                Value<DateTime> createdAt = const Value.absent(),
              }) => SpacesCompanion(
                id: id,
                name: name,
                lightLevel: lightLevel,
                airflowNote: airflowNote,
                measuredLux: measuredLux,
                sortOrder: sortOrder,
                createdAt: createdAt,
              ),
          createCompanionCallback:
              ({
                Value<int> id = const Value.absent(),
                required String name,
                required LightLevel lightLevel,
                Value<String> airflowNote = const Value.absent(),
                Value<int?> measuredLux = const Value.absent(),
                Value<int> sortOrder = const Value.absent(),
                Value<DateTime> createdAt = const Value.absent(),
              }) => SpacesCompanion.insert(
                id: id,
                name: name,
                lightLevel: lightLevel,
                airflowNote: airflowNote,
                measuredLux: measuredLux,
                sortOrder: sortOrder,
                createdAt: createdAt,
              ),
          withReferenceMapper: (p0) => p0
              .map(
                (e) => (
                  e.readTable<$SpacesTable, Space>(table),
                  $$SpacesTableReferences(db, table, e),
                ),
              )
              .toList(),
          prefetchHooksCallback:
              ({plantsRefs = false, wishlistItemsRefs = false}) {
                return PrefetchHooks(
                  db: db,
                  explicitlyWatchedTables: [
                    if (plantsRefs) db.plants,
                    if (wishlistItemsRefs) db.wishlistItems,
                  ],
                  addJoins: null,
                  getPrefetchedDataCallback: (items) async {
                    return [
                      if (plantsRefs)
                        await $_getPrefetchedDataByColumns<
                          Space,
                          $SpacesTable,
                          Plant,
                          $PlantsTable
                        >(
                          currentTable: table,
                          referencedTable: $$SpacesTableReferences
                              ._plantsRefsTable(db),
                          managerFromTypedResult: (p0) =>
                              $$SpacesTableReferences(db, table, p0).plantsRefs,
                          currentColumn: 'id',
                          referencedColumn: 'space_id',
                          typedResults: items,
                        ),
                      if (wishlistItemsRefs)
                        await $_getPrefetchedDataByColumns<
                          Space,
                          $SpacesTable,
                          WishlistItem,
                          $WishlistItemsTable
                        >(
                          currentTable: table,
                          referencedTable: $$SpacesTableReferences
                              ._wishlistItemsRefsTable(db),
                          managerFromTypedResult: (p0) =>
                              $$SpacesTableReferences(
                                db,
                                table,
                                p0,
                              ).wishlistItemsRefs,
                          currentColumn: 'id',
                          referencedColumn: 'target_space_id',
                          typedResults: items,
                        ),
                    ];
                  },
                );
              },
        ),
      );
}

typedef $$SpacesTableProcessedTableManager =
    ProcessedTableManager<
      _$AppDatabase,
      $SpacesTable,
      Space,
      $$SpacesTableFilterComposer,
      $$SpacesTableOrderingComposer,
      $$SpacesTableAnnotationComposer,
      $$SpacesTableCreateCompanionBuilder,
      $$SpacesTableUpdateCompanionBuilder,
      (Space, $$SpacesTableReferences),
      Space,
      PrefetchHooks Function({bool plantsRefs, bool wishlistItemsRefs})
    >;
typedef $$SoilMixesTableCreateCompanionBuilder = SoilMixesCompanion Function({
  Value<int> id,
  required String name,
  Value<String?> notes,
  Value<DateTime> createdAt,
});
typedef $$SoilMixesTableUpdateCompanionBuilder = SoilMixesCompanion Function({
  Value<int> id,
  Value<String> name,
  Value<String?> notes,
  Value<DateTime> createdAt,
});

final class $$SoilMixesTableReferences
    extends BaseReferences<_$AppDatabase, $SoilMixesTable, SoilMix> {
  $$SoilMixesTableReferences(super.$_db, super.$_table, super.$_typedResult);

  static MultiTypedResultKey<$SoilMixIngredientsTable, List<SoilMixIngredient>>
  _soilMixIngredientsRefsTable(_$AppDatabase db) =>
      MultiTypedResultKey.fromTable(
        db.soilMixIngredients,
        aliasName: 'soil_mixes__id__soil_mix_ingredients__mix_id',
      );

  $$SoilMixIngredientsTableProcessedTableManager get soilMixIngredientsRefs {
    final manager = $$SoilMixIngredientsTableTableManager(
      $_db,
      $_db.soilMixIngredients,
    ).filter((f) => f.mixId.id.sqlEquals($_itemColumn<int>('id')!));

    final cache = $_typedResult.readTableOrNull(
      _soilMixIngredientsRefsTable($_db),
    );
    return ProcessedTableManager(
      manager.$state.copyWith(prefetchedData: cache),
    );
  }

  static MultiTypedResultKey<$PlantsTable, List<Plant>> _plantsRefsTable(
    _$AppDatabase db,
  ) => MultiTypedResultKey.fromTable(
    db.plants,
    aliasName: 'soil_mixes__id__plants__soil_mix_id',
  );

  $$PlantsTableProcessedTableManager get plantsRefs {
    final manager = $$PlantsTableTableManager(
      $_db,
      $_db.plants,
    ).filter((f) => f.soilMixId.id.sqlEquals($_itemColumn<int>('id')!));

    final cache = $_typedResult.readTableOrNull(_plantsRefsTable($_db));
    return ProcessedTableManager(
      manager.$state.copyWith(prefetchedData: cache),
    );
  }
}

class $$SoilMixesTableFilterComposer
    extends Composer<_$AppDatabase, $SoilMixesTable> {
  $$SoilMixesTableFilterComposer({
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

  ColumnFilters<String> get notes => $composableBuilder(
    column: $table.notes,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<DateTime> get createdAt => $composableBuilder(
    column: $table.createdAt,
    builder: (column) => ColumnFilters(column),
  );

  Expression<bool> soilMixIngredientsRefs(
    Expression<bool> Function($$SoilMixIngredientsTableFilterComposer f) f,
  ) {
    final $$SoilMixIngredientsTableFilterComposer composer = $composerBuilder(
      composer: this,
      getCurrentColumn: (t) => t.id,
      referencedTable: $db.soilMixIngredients,
      getReferencedColumn: (t) => t.mixId,
      builder:
          (
            joinBuilder, {
            $addJoinBuilderToRootComposer,
            $removeJoinBuilderFromRootComposer,
          }) => $$SoilMixIngredientsTableFilterComposer(
            $db: $db,
            $table: $db.soilMixIngredients,
            $addJoinBuilderToRootComposer: $addJoinBuilderToRootComposer,
            joinBuilder: joinBuilder,
            $removeJoinBuilderFromRootComposer:
                $removeJoinBuilderFromRootComposer,
          ),
    );
    return f(composer);
  }

  Expression<bool> plantsRefs(
    Expression<bool> Function($$PlantsTableFilterComposer f) f,
  ) {
    final $$PlantsTableFilterComposer composer = $composerBuilder(
      composer: this,
      getCurrentColumn: (t) => t.id,
      referencedTable: $db.plants,
      getReferencedColumn: (t) => t.soilMixId,
      builder:
          (
            joinBuilder, {
            $addJoinBuilderToRootComposer,
            $removeJoinBuilderFromRootComposer,
          }) => $$PlantsTableFilterComposer(
            $db: $db,
            $table: $db.plants,
            $addJoinBuilderToRootComposer: $addJoinBuilderToRootComposer,
            joinBuilder: joinBuilder,
            $removeJoinBuilderFromRootComposer:
                $removeJoinBuilderFromRootComposer,
          ),
    );
    return f(composer);
  }
}

class $$SoilMixesTableOrderingComposer
    extends Composer<_$AppDatabase, $SoilMixesTable> {
  $$SoilMixesTableOrderingComposer({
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

  ColumnOrderings<String> get notes => $composableBuilder(
    column: $table.notes,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<DateTime> get createdAt => $composableBuilder(
    column: $table.createdAt,
    builder: (column) => ColumnOrderings(column),
  );
}

class $$SoilMixesTableAnnotationComposer
    extends Composer<_$AppDatabase, $SoilMixesTable> {
  $$SoilMixesTableAnnotationComposer({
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

  GeneratedColumn<String> get notes =>
      $composableBuilder(column: $table.notes, builder: (column) => column);

  GeneratedColumn<DateTime> get createdAt =>
      $composableBuilder(column: $table.createdAt, builder: (column) => column);

  Expression<T> soilMixIngredientsRefs<T extends Object>(
    Expression<T> Function($$SoilMixIngredientsTableAnnotationComposer a) f,
  ) {
    final $$SoilMixIngredientsTableAnnotationComposer composer =
        $composerBuilder(
          composer: this,
          getCurrentColumn: (t) => t.id,
          referencedTable: $db.soilMixIngredients,
          getReferencedColumn: (t) => t.mixId,
          builder:
              (
                joinBuilder, {
                $addJoinBuilderToRootComposer,
                $removeJoinBuilderFromRootComposer,
              }) => $$SoilMixIngredientsTableAnnotationComposer(
                $db: $db,
                $table: $db.soilMixIngredients,
                $addJoinBuilderToRootComposer: $addJoinBuilderToRootComposer,
                joinBuilder: joinBuilder,
                $removeJoinBuilderFromRootComposer:
                    $removeJoinBuilderFromRootComposer,
              ),
        );
    return f(composer);
  }

  Expression<T> plantsRefs<T extends Object>(
    Expression<T> Function($$PlantsTableAnnotationComposer a) f,
  ) {
    final $$PlantsTableAnnotationComposer composer = $composerBuilder(
      composer: this,
      getCurrentColumn: (t) => t.id,
      referencedTable: $db.plants,
      getReferencedColumn: (t) => t.soilMixId,
      builder:
          (
            joinBuilder, {
            $addJoinBuilderToRootComposer,
            $removeJoinBuilderFromRootComposer,
          }) => $$PlantsTableAnnotationComposer(
            $db: $db,
            $table: $db.plants,
            $addJoinBuilderToRootComposer: $addJoinBuilderToRootComposer,
            joinBuilder: joinBuilder,
            $removeJoinBuilderFromRootComposer:
                $removeJoinBuilderFromRootComposer,
          ),
    );
    return f(composer);
  }
}

class $$SoilMixesTableTableManager
    extends
        RootTableManager<
          _$AppDatabase,
          $SoilMixesTable,
          SoilMix,
          $$SoilMixesTableFilterComposer,
          $$SoilMixesTableOrderingComposer,
          $$SoilMixesTableAnnotationComposer,
          $$SoilMixesTableCreateCompanionBuilder,
          $$SoilMixesTableUpdateCompanionBuilder,
          (SoilMix, $$SoilMixesTableReferences),
          SoilMix,
          PrefetchHooks Function({bool soilMixIngredientsRefs, bool plantsRefs})
        > {
  $$SoilMixesTableTableManager(_$AppDatabase db, $SoilMixesTable table)
    : super(
        TableManagerState(
          db: db,
          table: table,
          createFilteringComposer: () =>
              $$SoilMixesTableFilterComposer($db: db, $table: table),
          createOrderingComposer: () =>
              $$SoilMixesTableOrderingComposer($db: db, $table: table),
          createComputedFieldComposer: () =>
              $$SoilMixesTableAnnotationComposer($db: db, $table: table),
          updateCompanionCallback:
              ({
                Value<int> id = const Value.absent(),
                Value<String> name = const Value.absent(),
                Value<String?> notes = const Value.absent(),
                Value<DateTime> createdAt = const Value.absent(),
              }) => SoilMixesCompanion(
                id: id,
                name: name,
                notes: notes,
                createdAt: createdAt,
              ),
          createCompanionCallback:
              ({
                Value<int> id = const Value.absent(),
                required String name,
                Value<String?> notes = const Value.absent(),
                Value<DateTime> createdAt = const Value.absent(),
              }) => SoilMixesCompanion.insert(
                id: id,
                name: name,
                notes: notes,
                createdAt: createdAt,
              ),
          withReferenceMapper: (p0) => p0
              .map(
                (e) => (
                  e.readTable<$SoilMixesTable, SoilMix>(table),
                  $$SoilMixesTableReferences(db, table, e),
                ),
              )
              .toList(),
          prefetchHooksCallback:
              ({soilMixIngredientsRefs = false, plantsRefs = false}) {
                return PrefetchHooks(
                  db: db,
                  explicitlyWatchedTables: [
                    if (soilMixIngredientsRefs) db.soilMixIngredients,
                    if (plantsRefs) db.plants,
                  ],
                  addJoins: null,
                  getPrefetchedDataCallback: (items) async {
                    return [
                      if (soilMixIngredientsRefs)
                        await $_getPrefetchedDataByColumns<
                          SoilMix,
                          $SoilMixesTable,
                          SoilMixIngredient,
                          $SoilMixIngredientsTable
                        >(
                          currentTable: table,
                          referencedTable: $$SoilMixesTableReferences
                              ._soilMixIngredientsRefsTable(db),
                          managerFromTypedResult: (p0) =>
                              $$SoilMixesTableReferences(
                                db,
                                table,
                                p0,
                              ).soilMixIngredientsRefs,
                          currentColumn: 'id',
                          referencedColumn: 'mix_id',
                          typedResults: items,
                        ),
                      if (plantsRefs)
                        await $_getPrefetchedDataByColumns<
                          SoilMix,
                          $SoilMixesTable,
                          Plant,
                          $PlantsTable
                        >(
                          currentTable: table,
                          referencedTable: $$SoilMixesTableReferences
                              ._plantsRefsTable(db),
                          managerFromTypedResult: (p0) =>
                              $$SoilMixesTableReferences(
                                db,
                                table,
                                p0,
                              ).plantsRefs,
                          currentColumn: 'id',
                          referencedColumn: 'soil_mix_id',
                          typedResults: items,
                        ),
                    ];
                  },
                );
              },
        ),
      );
}

typedef $$SoilMixesTableProcessedTableManager =
    ProcessedTableManager<
      _$AppDatabase,
      $SoilMixesTable,
      SoilMix,
      $$SoilMixesTableFilterComposer,
      $$SoilMixesTableOrderingComposer,
      $$SoilMixesTableAnnotationComposer,
      $$SoilMixesTableCreateCompanionBuilder,
      $$SoilMixesTableUpdateCompanionBuilder,
      (SoilMix, $$SoilMixesTableReferences),
      SoilMix,
      PrefetchHooks Function({bool soilMixIngredientsRefs, bool plantsRefs})
    >;
typedef $$SoilMixIngredientsTableCreateCompanionBuilder =
    SoilMixIngredientsCompanion Function({
      Value<int> id,
      required int mixId,
      required String ingredientName,
      required int percentage,
      required String colorHex,
    });
typedef $$SoilMixIngredientsTableUpdateCompanionBuilder =
    SoilMixIngredientsCompanion Function({
      Value<int> id,
      Value<int> mixId,
      Value<String> ingredientName,
      Value<int> percentage,
      Value<String> colorHex,
    });

final class $$SoilMixIngredientsTableReferences
    extends
        BaseReferences<
          _$AppDatabase,
          $SoilMixIngredientsTable,
          SoilMixIngredient
        > {
  $$SoilMixIngredientsTableReferences(
    super.$_db,
    super.$_table,
    super.$_typedResult,
  );

  static $SoilMixesTable _mixIdTable(_$AppDatabase db) =>
      db.soilMixes.createAlias('soil_mix_ingredients__mix_id__soil_mixes__id');

  $$SoilMixesTableProcessedTableManager get mixId {
    final $_column = $_itemColumn<int>('mix_id')!;

    final manager = $$SoilMixesTableTableManager(
      $_db,
      $_db.soilMixes,
    ).filter((f) => f.id.sqlEquals($_column));
    final item = $_typedResult.readTableOrNull(_mixIdTable($_db));
    if (item == null) return manager;
    return ProcessedTableManager(
      manager.$state.copyWith(prefetchedData: [item]),
    );
  }
}

class $$SoilMixIngredientsTableFilterComposer
    extends Composer<_$AppDatabase, $SoilMixIngredientsTable> {
  $$SoilMixIngredientsTableFilterComposer({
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

  ColumnFilters<String> get ingredientName => $composableBuilder(
    column: $table.ingredientName,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<int> get percentage => $composableBuilder(
    column: $table.percentage,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get colorHex => $composableBuilder(
    column: $table.colorHex,
    builder: (column) => ColumnFilters(column),
  );

  $$SoilMixesTableFilterComposer get mixId {
    final $$SoilMixesTableFilterComposer composer = $composerBuilder(
      composer: this,
      getCurrentColumn: (t) => t.mixId,
      referencedTable: $db.soilMixes,
      getReferencedColumn: (t) => t.id,
      builder:
          (
            joinBuilder, {
            $addJoinBuilderToRootComposer,
            $removeJoinBuilderFromRootComposer,
          }) => $$SoilMixesTableFilterComposer(
            $db: $db,
            $table: $db.soilMixes,
            $addJoinBuilderToRootComposer: $addJoinBuilderToRootComposer,
            joinBuilder: joinBuilder,
            $removeJoinBuilderFromRootComposer:
                $removeJoinBuilderFromRootComposer,
          ),
    );
    return composer;
  }
}

class $$SoilMixIngredientsTableOrderingComposer
    extends Composer<_$AppDatabase, $SoilMixIngredientsTable> {
  $$SoilMixIngredientsTableOrderingComposer({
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

  ColumnOrderings<String> get ingredientName => $composableBuilder(
    column: $table.ingredientName,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<int> get percentage => $composableBuilder(
    column: $table.percentage,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get colorHex => $composableBuilder(
    column: $table.colorHex,
    builder: (column) => ColumnOrderings(column),
  );

  $$SoilMixesTableOrderingComposer get mixId {
    final $$SoilMixesTableOrderingComposer composer = $composerBuilder(
      composer: this,
      getCurrentColumn: (t) => t.mixId,
      referencedTable: $db.soilMixes,
      getReferencedColumn: (t) => t.id,
      builder:
          (
            joinBuilder, {
            $addJoinBuilderToRootComposer,
            $removeJoinBuilderFromRootComposer,
          }) => $$SoilMixesTableOrderingComposer(
            $db: $db,
            $table: $db.soilMixes,
            $addJoinBuilderToRootComposer: $addJoinBuilderToRootComposer,
            joinBuilder: joinBuilder,
            $removeJoinBuilderFromRootComposer:
                $removeJoinBuilderFromRootComposer,
          ),
    );
    return composer;
  }
}

class $$SoilMixIngredientsTableAnnotationComposer
    extends Composer<_$AppDatabase, $SoilMixIngredientsTable> {
  $$SoilMixIngredientsTableAnnotationComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  GeneratedColumn<int> get id =>
      $composableBuilder(column: $table.id, builder: (column) => column);

  GeneratedColumn<String> get ingredientName => $composableBuilder(
    column: $table.ingredientName,
    builder: (column) => column,
  );

  GeneratedColumn<int> get percentage => $composableBuilder(
    column: $table.percentage,
    builder: (column) => column,
  );

  GeneratedColumn<String> get colorHex =>
      $composableBuilder(column: $table.colorHex, builder: (column) => column);

  $$SoilMixesTableAnnotationComposer get mixId {
    final $$SoilMixesTableAnnotationComposer composer = $composerBuilder(
      composer: this,
      getCurrentColumn: (t) => t.mixId,
      referencedTable: $db.soilMixes,
      getReferencedColumn: (t) => t.id,
      builder:
          (
            joinBuilder, {
            $addJoinBuilderToRootComposer,
            $removeJoinBuilderFromRootComposer,
          }) => $$SoilMixesTableAnnotationComposer(
            $db: $db,
            $table: $db.soilMixes,
            $addJoinBuilderToRootComposer: $addJoinBuilderToRootComposer,
            joinBuilder: joinBuilder,
            $removeJoinBuilderFromRootComposer:
                $removeJoinBuilderFromRootComposer,
          ),
    );
    return composer;
  }
}

class $$SoilMixIngredientsTableTableManager
    extends
        RootTableManager<
          _$AppDatabase,
          $SoilMixIngredientsTable,
          SoilMixIngredient,
          $$SoilMixIngredientsTableFilterComposer,
          $$SoilMixIngredientsTableOrderingComposer,
          $$SoilMixIngredientsTableAnnotationComposer,
          $$SoilMixIngredientsTableCreateCompanionBuilder,
          $$SoilMixIngredientsTableUpdateCompanionBuilder,
          (SoilMixIngredient, $$SoilMixIngredientsTableReferences),
          SoilMixIngredient,
          PrefetchHooks Function({bool mixId})
        > {
  $$SoilMixIngredientsTableTableManager(
    _$AppDatabase db,
    $SoilMixIngredientsTable table,
  ) : super(
        TableManagerState(
          db: db,
          table: table,
          createFilteringComposer: () =>
              $$SoilMixIngredientsTableFilterComposer($db: db, $table: table),
          createOrderingComposer: () =>
              $$SoilMixIngredientsTableOrderingComposer($db: db, $table: table),
          createComputedFieldComposer: () =>
              $$SoilMixIngredientsTableAnnotationComposer(
                $db: db,
                $table: table,
              ),
          updateCompanionCallback:
              ({
                Value<int> id = const Value.absent(),
                Value<int> mixId = const Value.absent(),
                Value<String> ingredientName = const Value.absent(),
                Value<int> percentage = const Value.absent(),
                Value<String> colorHex = const Value.absent(),
              }) => SoilMixIngredientsCompanion(
                id: id,
                mixId: mixId,
                ingredientName: ingredientName,
                percentage: percentage,
                colorHex: colorHex,
              ),
          createCompanionCallback:
              ({
                Value<int> id = const Value.absent(),
                required int mixId,
                required String ingredientName,
                required int percentage,
                required String colorHex,
              }) => SoilMixIngredientsCompanion.insert(
                id: id,
                mixId: mixId,
                ingredientName: ingredientName,
                percentage: percentage,
                colorHex: colorHex,
              ),
          withReferenceMapper: (p0) => p0
              .map(
                (e) => (
                  e.readTable<$SoilMixIngredientsTable, SoilMixIngredient>(
                    table,
                  ),
                  $$SoilMixIngredientsTableReferences(db, table, e),
                ),
              )
              .toList(),
          prefetchHooksCallback: ({mixId = false}) {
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
                    if (mixId) {
                      state = state.withJoin(
                        currentTable: table,
                        currentColumn: table.mixId,
                        referencedTable: $$SoilMixIngredientsTableReferences
                            ._mixIdTable(db),
                        referencedColumn: $$SoilMixIngredientsTableReferences
                            ._mixIdTable(db)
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

typedef $$SoilMixIngredientsTableProcessedTableManager =
    ProcessedTableManager<
      _$AppDatabase,
      $SoilMixIngredientsTable,
      SoilMixIngredient,
      $$SoilMixIngredientsTableFilterComposer,
      $$SoilMixIngredientsTableOrderingComposer,
      $$SoilMixIngredientsTableAnnotationComposer,
      $$SoilMixIngredientsTableCreateCompanionBuilder,
      $$SoilMixIngredientsTableUpdateCompanionBuilder,
      (SoilMixIngredient, $$SoilMixIngredientsTableReferences),
      SoilMixIngredient,
      PrefetchHooks Function({bool mixId})
    >;
typedef $$FertilizersTableCreateCompanionBuilder =
    FertilizersCompanion Function({
      Value<int> id,
      required String name,
      Value<String?> npkRatio,
      Value<String?> defaultDilution,
      Value<String?> notes,
      Value<DateTime> createdAt,
    });
typedef $$FertilizersTableUpdateCompanionBuilder =
    FertilizersCompanion Function({
      Value<int> id,
      Value<String> name,
      Value<String?> npkRatio,
      Value<String?> defaultDilution,
      Value<String?> notes,
      Value<DateTime> createdAt,
    });

final class $$FertilizersTableReferences
    extends BaseReferences<_$AppDatabase, $FertilizersTable, Fertilizer> {
  $$FertilizersTableReferences(super.$_db, super.$_table, super.$_typedResult);

  static MultiTypedResultKey<$CareSchedulesTable, List<CareSchedule>>
  _careSchedulesRefsTable(_$AppDatabase db) => MultiTypedResultKey.fromTable(
    db.careSchedules,
    aliasName: 'fertilizers__id__care_schedules__fertilizer_id',
  );

  $$CareSchedulesTableProcessedTableManager get careSchedulesRefs {
    final manager = $$CareSchedulesTableTableManager(
      $_db,
      $_db.careSchedules,
    ).filter((f) => f.fertilizerId.id.sqlEquals($_itemColumn<int>('id')!));

    final cache = $_typedResult.readTableOrNull(_careSchedulesRefsTable($_db));
    return ProcessedTableManager(
      manager.$state.copyWith(prefetchedData: cache),
    );
  }

  static MultiTypedResultKey<$CareLogsTable, List<CareLog>> _careLogsRefsTable(
    _$AppDatabase db,
  ) => MultiTypedResultKey.fromTable(
    db.careLogs,
    aliasName: 'fertilizers__id__care_logs__fertilizer_id',
  );

  $$CareLogsTableProcessedTableManager get careLogsRefs {
    final manager = $$CareLogsTableTableManager(
      $_db,
      $_db.careLogs,
    ).filter((f) => f.fertilizerId.id.sqlEquals($_itemColumn<int>('id')!));

    final cache = $_typedResult.readTableOrNull(_careLogsRefsTable($_db));
    return ProcessedTableManager(
      manager.$state.copyWith(prefetchedData: cache),
    );
  }
}

class $$FertilizersTableFilterComposer
    extends Composer<_$AppDatabase, $FertilizersTable> {
  $$FertilizersTableFilterComposer({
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

  ColumnFilters<String> get npkRatio => $composableBuilder(
    column: $table.npkRatio,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get defaultDilution => $composableBuilder(
    column: $table.defaultDilution,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get notes => $composableBuilder(
    column: $table.notes,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<DateTime> get createdAt => $composableBuilder(
    column: $table.createdAt,
    builder: (column) => ColumnFilters(column),
  );

  Expression<bool> careSchedulesRefs(
    Expression<bool> Function($$CareSchedulesTableFilterComposer f) f,
  ) {
    final $$CareSchedulesTableFilterComposer composer = $composerBuilder(
      composer: this,
      getCurrentColumn: (t) => t.id,
      referencedTable: $db.careSchedules,
      getReferencedColumn: (t) => t.fertilizerId,
      builder:
          (
            joinBuilder, {
            $addJoinBuilderToRootComposer,
            $removeJoinBuilderFromRootComposer,
          }) => $$CareSchedulesTableFilterComposer(
            $db: $db,
            $table: $db.careSchedules,
            $addJoinBuilderToRootComposer: $addJoinBuilderToRootComposer,
            joinBuilder: joinBuilder,
            $removeJoinBuilderFromRootComposer:
                $removeJoinBuilderFromRootComposer,
          ),
    );
    return f(composer);
  }

  Expression<bool> careLogsRefs(
    Expression<bool> Function($$CareLogsTableFilterComposer f) f,
  ) {
    final $$CareLogsTableFilterComposer composer = $composerBuilder(
      composer: this,
      getCurrentColumn: (t) => t.id,
      referencedTable: $db.careLogs,
      getReferencedColumn: (t) => t.fertilizerId,
      builder:
          (
            joinBuilder, {
            $addJoinBuilderToRootComposer,
            $removeJoinBuilderFromRootComposer,
          }) => $$CareLogsTableFilterComposer(
            $db: $db,
            $table: $db.careLogs,
            $addJoinBuilderToRootComposer: $addJoinBuilderToRootComposer,
            joinBuilder: joinBuilder,
            $removeJoinBuilderFromRootComposer:
                $removeJoinBuilderFromRootComposer,
          ),
    );
    return f(composer);
  }
}

class $$FertilizersTableOrderingComposer
    extends Composer<_$AppDatabase, $FertilizersTable> {
  $$FertilizersTableOrderingComposer({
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

  ColumnOrderings<String> get npkRatio => $composableBuilder(
    column: $table.npkRatio,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get defaultDilution => $composableBuilder(
    column: $table.defaultDilution,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get notes => $composableBuilder(
    column: $table.notes,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<DateTime> get createdAt => $composableBuilder(
    column: $table.createdAt,
    builder: (column) => ColumnOrderings(column),
  );
}

class $$FertilizersTableAnnotationComposer
    extends Composer<_$AppDatabase, $FertilizersTable> {
  $$FertilizersTableAnnotationComposer({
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

  GeneratedColumn<String> get npkRatio =>
      $composableBuilder(column: $table.npkRatio, builder: (column) => column);

  GeneratedColumn<String> get defaultDilution => $composableBuilder(
    column: $table.defaultDilution,
    builder: (column) => column,
  );

  GeneratedColumn<String> get notes =>
      $composableBuilder(column: $table.notes, builder: (column) => column);

  GeneratedColumn<DateTime> get createdAt =>
      $composableBuilder(column: $table.createdAt, builder: (column) => column);

  Expression<T> careSchedulesRefs<T extends Object>(
    Expression<T> Function($$CareSchedulesTableAnnotationComposer a) f,
  ) {
    final $$CareSchedulesTableAnnotationComposer composer = $composerBuilder(
      composer: this,
      getCurrentColumn: (t) => t.id,
      referencedTable: $db.careSchedules,
      getReferencedColumn: (t) => t.fertilizerId,
      builder:
          (
            joinBuilder, {
            $addJoinBuilderToRootComposer,
            $removeJoinBuilderFromRootComposer,
          }) => $$CareSchedulesTableAnnotationComposer(
            $db: $db,
            $table: $db.careSchedules,
            $addJoinBuilderToRootComposer: $addJoinBuilderToRootComposer,
            joinBuilder: joinBuilder,
            $removeJoinBuilderFromRootComposer:
                $removeJoinBuilderFromRootComposer,
          ),
    );
    return f(composer);
  }

  Expression<T> careLogsRefs<T extends Object>(
    Expression<T> Function($$CareLogsTableAnnotationComposer a) f,
  ) {
    final $$CareLogsTableAnnotationComposer composer = $composerBuilder(
      composer: this,
      getCurrentColumn: (t) => t.id,
      referencedTable: $db.careLogs,
      getReferencedColumn: (t) => t.fertilizerId,
      builder:
          (
            joinBuilder, {
            $addJoinBuilderToRootComposer,
            $removeJoinBuilderFromRootComposer,
          }) => $$CareLogsTableAnnotationComposer(
            $db: $db,
            $table: $db.careLogs,
            $addJoinBuilderToRootComposer: $addJoinBuilderToRootComposer,
            joinBuilder: joinBuilder,
            $removeJoinBuilderFromRootComposer:
                $removeJoinBuilderFromRootComposer,
          ),
    );
    return f(composer);
  }
}

class $$FertilizersTableTableManager
    extends
        RootTableManager<
          _$AppDatabase,
          $FertilizersTable,
          Fertilizer,
          $$FertilizersTableFilterComposer,
          $$FertilizersTableOrderingComposer,
          $$FertilizersTableAnnotationComposer,
          $$FertilizersTableCreateCompanionBuilder,
          $$FertilizersTableUpdateCompanionBuilder,
          (Fertilizer, $$FertilizersTableReferences),
          Fertilizer,
          PrefetchHooks Function({bool careSchedulesRefs, bool careLogsRefs})
        > {
  $$FertilizersTableTableManager(_$AppDatabase db, $FertilizersTable table)
    : super(
        TableManagerState(
          db: db,
          table: table,
          createFilteringComposer: () =>
              $$FertilizersTableFilterComposer($db: db, $table: table),
          createOrderingComposer: () =>
              $$FertilizersTableOrderingComposer($db: db, $table: table),
          createComputedFieldComposer: () =>
              $$FertilizersTableAnnotationComposer($db: db, $table: table),
          updateCompanionCallback:
              ({
                Value<int> id = const Value.absent(),
                Value<String> name = const Value.absent(),
                Value<String?> npkRatio = const Value.absent(),
                Value<String?> defaultDilution = const Value.absent(),
                Value<String?> notes = const Value.absent(),
                Value<DateTime> createdAt = const Value.absent(),
              }) => FertilizersCompanion(
                id: id,
                name: name,
                npkRatio: npkRatio,
                defaultDilution: defaultDilution,
                notes: notes,
                createdAt: createdAt,
              ),
          createCompanionCallback:
              ({
                Value<int> id = const Value.absent(),
                required String name,
                Value<String?> npkRatio = const Value.absent(),
                Value<String?> defaultDilution = const Value.absent(),
                Value<String?> notes = const Value.absent(),
                Value<DateTime> createdAt = const Value.absent(),
              }) => FertilizersCompanion.insert(
                id: id,
                name: name,
                npkRatio: npkRatio,
                defaultDilution: defaultDilution,
                notes: notes,
                createdAt: createdAt,
              ),
          withReferenceMapper: (p0) => p0
              .map(
                (e) => (
                  e.readTable<$FertilizersTable, Fertilizer>(table),
                  $$FertilizersTableReferences(db, table, e),
                ),
              )
              .toList(),
          prefetchHooksCallback:
              ({careSchedulesRefs = false, careLogsRefs = false}) {
                return PrefetchHooks(
                  db: db,
                  explicitlyWatchedTables: [
                    if (careSchedulesRefs) db.careSchedules,
                    if (careLogsRefs) db.careLogs,
                  ],
                  addJoins: null,
                  getPrefetchedDataCallback: (items) async {
                    return [
                      if (careSchedulesRefs)
                        await $_getPrefetchedDataByColumns<
                          Fertilizer,
                          $FertilizersTable,
                          CareSchedule,
                          $CareSchedulesTable
                        >(
                          currentTable: table,
                          referencedTable: $$FertilizersTableReferences
                              ._careSchedulesRefsTable(db),
                          managerFromTypedResult: (p0) =>
                              $$FertilizersTableReferences(
                                db,
                                table,
                                p0,
                              ).careSchedulesRefs,
                          currentColumn: 'id',
                          referencedColumn: 'fertilizer_id',
                          typedResults: items,
                        ),
                      if (careLogsRefs)
                        await $_getPrefetchedDataByColumns<
                          Fertilizer,
                          $FertilizersTable,
                          CareLog,
                          $CareLogsTable
                        >(
                          currentTable: table,
                          referencedTable: $$FertilizersTableReferences
                              ._careLogsRefsTable(db),
                          managerFromTypedResult: (p0) =>
                              $$FertilizersTableReferences(
                                db,
                                table,
                                p0,
                              ).careLogsRefs,
                          currentColumn: 'id',
                          referencedColumn: 'fertilizer_id',
                          typedResults: items,
                        ),
                    ];
                  },
                );
              },
        ),
      );
}

typedef $$FertilizersTableProcessedTableManager =
    ProcessedTableManager<
      _$AppDatabase,
      $FertilizersTable,
      Fertilizer,
      $$FertilizersTableFilterComposer,
      $$FertilizersTableOrderingComposer,
      $$FertilizersTableAnnotationComposer,
      $$FertilizersTableCreateCompanionBuilder,
      $$FertilizersTableUpdateCompanionBuilder,
      (Fertilizer, $$FertilizersTableReferences),
      Fertilizer,
      PrefetchHooks Function({bool careSchedulesRefs, bool careLogsRefs})
    >;
typedef $$PlantsTableCreateCompanionBuilder = PlantsCompanion Function({
  Value<int> id,
  required int spaceId,
  Value<int?> soilMixId,
  required String nickname,
  required String speciesName,
  Value<String?> coverPhotoPath,
  Value<DateTime?> acquiredAt,
  required PotMaterial potMaterial,
  Value<double?> potSizeInches,
  Value<bool> hasDrainage,
  required WateringMethod wateringMethod,
  Value<bool> mistingSensitive,
  Value<bool?> petSafe,
  Value<PlantStatus> status,
  Value<String?> notes,
  Value<DateTime> createdAt,
});
typedef $$PlantsTableUpdateCompanionBuilder = PlantsCompanion Function({
  Value<int> id,
  Value<int> spaceId,
  Value<int?> soilMixId,
  Value<String> nickname,
  Value<String> speciesName,
  Value<String?> coverPhotoPath,
  Value<DateTime?> acquiredAt,
  Value<PotMaterial> potMaterial,
  Value<double?> potSizeInches,
  Value<bool> hasDrainage,
  Value<WateringMethod> wateringMethod,
  Value<bool> mistingSensitive,
  Value<bool?> petSafe,
  Value<PlantStatus> status,
  Value<String?> notes,
  Value<DateTime> createdAt,
});

final class $$PlantsTableReferences
    extends BaseReferences<_$AppDatabase, $PlantsTable, Plant> {
  $$PlantsTableReferences(super.$_db, super.$_table, super.$_typedResult);

  static $SpacesTable _spaceIdTable(_$AppDatabase db) =>
      db.spaces.createAlias('plants__space_id__spaces__id');

  $$SpacesTableProcessedTableManager get spaceId {
    final $_column = $_itemColumn<int>('space_id')!;

    final manager = $$SpacesTableTableManager(
      $_db,
      $_db.spaces,
    ).filter((f) => f.id.sqlEquals($_column));
    final item = $_typedResult.readTableOrNull(_spaceIdTable($_db));
    if (item == null) return manager;
    return ProcessedTableManager(
      manager.$state.copyWith(prefetchedData: [item]),
    );
  }

  static $SoilMixesTable _soilMixIdTable(_$AppDatabase db) =>
      db.soilMixes.createAlias('plants__soil_mix_id__soil_mixes__id');

  $$SoilMixesTableProcessedTableManager? get soilMixId {
    final $_column = $_itemColumn<int>('soil_mix_id');
    if ($_column == null) return null;
    final manager = $$SoilMixesTableTableManager(
      $_db,
      $_db.soilMixes,
    ).filter((f) => f.id.sqlEquals($_column));
    final item = $_typedResult.readTableOrNull(_soilMixIdTable($_db));
    if (item == null) return manager;
    return ProcessedTableManager(
      manager.$state.copyWith(prefetchedData: [item]),
    );
  }

  static MultiTypedResultKey<$CareSchedulesTable, List<CareSchedule>>
  _careSchedulesRefsTable(_$AppDatabase db) => MultiTypedResultKey.fromTable(
    db.careSchedules,
    aliasName: 'plants__id__care_schedules__plant_id',
  );

  $$CareSchedulesTableProcessedTableManager get careSchedulesRefs {
    final manager = $$CareSchedulesTableTableManager(
      $_db,
      $_db.careSchedules,
    ).filter((f) => f.plantId.id.sqlEquals($_itemColumn<int>('id')!));

    final cache = $_typedResult.readTableOrNull(_careSchedulesRefsTable($_db));
    return ProcessedTableManager(
      manager.$state.copyWith(prefetchedData: cache),
    );
  }

  static MultiTypedResultKey<$CareLogsTable, List<CareLog>> _careLogsRefsTable(
    _$AppDatabase db,
  ) => MultiTypedResultKey.fromTable(
    db.careLogs,
    aliasName: 'plants__id__care_logs__plant_id',
  );

  $$CareLogsTableProcessedTableManager get careLogsRefs {
    final manager = $$CareLogsTableTableManager(
      $_db,
      $_db.careLogs,
    ).filter((f) => f.plantId.id.sqlEquals($_itemColumn<int>('id')!));

    final cache = $_typedResult.readTableOrNull(_careLogsRefsTable($_db));
    return ProcessedTableManager(
      manager.$state.copyWith(prefetchedData: cache),
    );
  }

  static MultiTypedResultKey<$GrowthPhotosTable, List<GrowthPhoto>>
  _growthPhotosRefsTable(_$AppDatabase db) => MultiTypedResultKey.fromTable(
    db.growthPhotos,
    aliasName: 'plants__id__growth_photos__plant_id',
  );

  $$GrowthPhotosTableProcessedTableManager get growthPhotosRefs {
    final manager = $$GrowthPhotosTableTableManager(
      $_db,
      $_db.growthPhotos,
    ).filter((f) => f.plantId.id.sqlEquals($_itemColumn<int>('id')!));

    final cache = $_typedResult.readTableOrNull(_growthPhotosRefsTable($_db));
    return ProcessedTableManager(
      manager.$state.copyWith(prefetchedData: cache),
    );
  }

  static MultiTypedResultKey<$PropagationsTable, List<Propagation>>
  _propagationsRefsTable(_$AppDatabase db) => MultiTypedResultKey.fromTable(
    db.propagations,
    aliasName: 'plants__id__propagations__parent_plant_id',
  );

  $$PropagationsTableProcessedTableManager get propagationsRefs {
    final manager = $$PropagationsTableTableManager(
      $_db,
      $_db.propagations,
    ).filter((f) => f.parentPlantId.id.sqlEquals($_itemColumn<int>('id')!));

    final cache = $_typedResult.readTableOrNull(_propagationsRefsTable($_db));
    return ProcessedTableManager(
      manager.$state.copyWith(prefetchedData: cache),
    );
  }

  static MultiTypedResultKey<$HealthDiagnosesTable, List<HealthDiagnose>>
  _healthDiagnosesRefsTable(_$AppDatabase db) => MultiTypedResultKey.fromTable(
    db.healthDiagnoses,
    aliasName: 'plants__id__health_diagnoses__plant_id',
  );

  $$HealthDiagnosesTableProcessedTableManager get healthDiagnosesRefs {
    final manager = $$HealthDiagnosesTableTableManager(
      $_db,
      $_db.healthDiagnoses,
    ).filter((f) => f.plantId.id.sqlEquals($_itemColumn<int>('id')!));

    final cache = $_typedResult.readTableOrNull(
      _healthDiagnosesRefsTable($_db),
    );
    return ProcessedTableManager(
      manager.$state.copyWith(prefetchedData: cache),
    );
  }
}

class $$PlantsTableFilterComposer
    extends Composer<_$AppDatabase, $PlantsTable> {
  $$PlantsTableFilterComposer({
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

  ColumnFilters<String> get nickname => $composableBuilder(
    column: $table.nickname,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get speciesName => $composableBuilder(
    column: $table.speciesName,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get coverPhotoPath => $composableBuilder(
    column: $table.coverPhotoPath,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<DateTime> get acquiredAt => $composableBuilder(
    column: $table.acquiredAt,
    builder: (column) => ColumnFilters(column),
  );

  ColumnWithTypeConverterFilters<PotMaterial, PotMaterial, String>
  get potMaterial => $composableBuilder(
    column: $table.potMaterial,
    builder: (column) => ColumnWithTypeConverterFilters(column),
  );

  ColumnFilters<double> get potSizeInches => $composableBuilder(
    column: $table.potSizeInches,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<bool> get hasDrainage => $composableBuilder(
    column: $table.hasDrainage,
    builder: (column) => ColumnFilters(column),
  );

  ColumnWithTypeConverterFilters<WateringMethod, WateringMethod, String>
  get wateringMethod => $composableBuilder(
    column: $table.wateringMethod,
    builder: (column) => ColumnWithTypeConverterFilters(column),
  );

  ColumnFilters<bool> get mistingSensitive => $composableBuilder(
    column: $table.mistingSensitive,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<bool> get petSafe => $composableBuilder(
    column: $table.petSafe,
    builder: (column) => ColumnFilters(column),
  );

  ColumnWithTypeConverterFilters<PlantStatus, PlantStatus, String> get status =>
      $composableBuilder(
        column: $table.status,
        builder: (column) => ColumnWithTypeConverterFilters(column),
      );

  ColumnFilters<String> get notes => $composableBuilder(
    column: $table.notes,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<DateTime> get createdAt => $composableBuilder(
    column: $table.createdAt,
    builder: (column) => ColumnFilters(column),
  );

  $$SpacesTableFilterComposer get spaceId {
    final $$SpacesTableFilterComposer composer = $composerBuilder(
      composer: this,
      getCurrentColumn: (t) => t.spaceId,
      referencedTable: $db.spaces,
      getReferencedColumn: (t) => t.id,
      builder:
          (
            joinBuilder, {
            $addJoinBuilderToRootComposer,
            $removeJoinBuilderFromRootComposer,
          }) => $$SpacesTableFilterComposer(
            $db: $db,
            $table: $db.spaces,
            $addJoinBuilderToRootComposer: $addJoinBuilderToRootComposer,
            joinBuilder: joinBuilder,
            $removeJoinBuilderFromRootComposer:
                $removeJoinBuilderFromRootComposer,
          ),
    );
    return composer;
  }

  $$SoilMixesTableFilterComposer get soilMixId {
    final $$SoilMixesTableFilterComposer composer = $composerBuilder(
      composer: this,
      getCurrentColumn: (t) => t.soilMixId,
      referencedTable: $db.soilMixes,
      getReferencedColumn: (t) => t.id,
      builder:
          (
            joinBuilder, {
            $addJoinBuilderToRootComposer,
            $removeJoinBuilderFromRootComposer,
          }) => $$SoilMixesTableFilterComposer(
            $db: $db,
            $table: $db.soilMixes,
            $addJoinBuilderToRootComposer: $addJoinBuilderToRootComposer,
            joinBuilder: joinBuilder,
            $removeJoinBuilderFromRootComposer:
                $removeJoinBuilderFromRootComposer,
          ),
    );
    return composer;
  }

  Expression<bool> careSchedulesRefs(
    Expression<bool> Function($$CareSchedulesTableFilterComposer f) f,
  ) {
    final $$CareSchedulesTableFilterComposer composer = $composerBuilder(
      composer: this,
      getCurrentColumn: (t) => t.id,
      referencedTable: $db.careSchedules,
      getReferencedColumn: (t) => t.plantId,
      builder:
          (
            joinBuilder, {
            $addJoinBuilderToRootComposer,
            $removeJoinBuilderFromRootComposer,
          }) => $$CareSchedulesTableFilterComposer(
            $db: $db,
            $table: $db.careSchedules,
            $addJoinBuilderToRootComposer: $addJoinBuilderToRootComposer,
            joinBuilder: joinBuilder,
            $removeJoinBuilderFromRootComposer:
                $removeJoinBuilderFromRootComposer,
          ),
    );
    return f(composer);
  }

  Expression<bool> careLogsRefs(
    Expression<bool> Function($$CareLogsTableFilterComposer f) f,
  ) {
    final $$CareLogsTableFilterComposer composer = $composerBuilder(
      composer: this,
      getCurrentColumn: (t) => t.id,
      referencedTable: $db.careLogs,
      getReferencedColumn: (t) => t.plantId,
      builder:
          (
            joinBuilder, {
            $addJoinBuilderToRootComposer,
            $removeJoinBuilderFromRootComposer,
          }) => $$CareLogsTableFilterComposer(
            $db: $db,
            $table: $db.careLogs,
            $addJoinBuilderToRootComposer: $addJoinBuilderToRootComposer,
            joinBuilder: joinBuilder,
            $removeJoinBuilderFromRootComposer:
                $removeJoinBuilderFromRootComposer,
          ),
    );
    return f(composer);
  }

  Expression<bool> growthPhotosRefs(
    Expression<bool> Function($$GrowthPhotosTableFilterComposer f) f,
  ) {
    final $$GrowthPhotosTableFilterComposer composer = $composerBuilder(
      composer: this,
      getCurrentColumn: (t) => t.id,
      referencedTable: $db.growthPhotos,
      getReferencedColumn: (t) => t.plantId,
      builder:
          (
            joinBuilder, {
            $addJoinBuilderToRootComposer,
            $removeJoinBuilderFromRootComposer,
          }) => $$GrowthPhotosTableFilterComposer(
            $db: $db,
            $table: $db.growthPhotos,
            $addJoinBuilderToRootComposer: $addJoinBuilderToRootComposer,
            joinBuilder: joinBuilder,
            $removeJoinBuilderFromRootComposer:
                $removeJoinBuilderFromRootComposer,
          ),
    );
    return f(composer);
  }

  Expression<bool> propagationsRefs(
    Expression<bool> Function($$PropagationsTableFilterComposer f) f,
  ) {
    final $$PropagationsTableFilterComposer composer = $composerBuilder(
      composer: this,
      getCurrentColumn: (t) => t.id,
      referencedTable: $db.propagations,
      getReferencedColumn: (t) => t.parentPlantId,
      builder:
          (
            joinBuilder, {
            $addJoinBuilderToRootComposer,
            $removeJoinBuilderFromRootComposer,
          }) => $$PropagationsTableFilterComposer(
            $db: $db,
            $table: $db.propagations,
            $addJoinBuilderToRootComposer: $addJoinBuilderToRootComposer,
            joinBuilder: joinBuilder,
            $removeJoinBuilderFromRootComposer:
                $removeJoinBuilderFromRootComposer,
          ),
    );
    return f(composer);
  }

  Expression<bool> healthDiagnosesRefs(
    Expression<bool> Function($$HealthDiagnosesTableFilterComposer f) f,
  ) {
    final $$HealthDiagnosesTableFilterComposer composer = $composerBuilder(
      composer: this,
      getCurrentColumn: (t) => t.id,
      referencedTable: $db.healthDiagnoses,
      getReferencedColumn: (t) => t.plantId,
      builder:
          (
            joinBuilder, {
            $addJoinBuilderToRootComposer,
            $removeJoinBuilderFromRootComposer,
          }) => $$HealthDiagnosesTableFilterComposer(
            $db: $db,
            $table: $db.healthDiagnoses,
            $addJoinBuilderToRootComposer: $addJoinBuilderToRootComposer,
            joinBuilder: joinBuilder,
            $removeJoinBuilderFromRootComposer:
                $removeJoinBuilderFromRootComposer,
          ),
    );
    return f(composer);
  }
}

class $$PlantsTableOrderingComposer
    extends Composer<_$AppDatabase, $PlantsTable> {
  $$PlantsTableOrderingComposer({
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

  ColumnOrderings<String> get nickname => $composableBuilder(
    column: $table.nickname,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get speciesName => $composableBuilder(
    column: $table.speciesName,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get coverPhotoPath => $composableBuilder(
    column: $table.coverPhotoPath,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<DateTime> get acquiredAt => $composableBuilder(
    column: $table.acquiredAt,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get potMaterial => $composableBuilder(
    column: $table.potMaterial,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<double> get potSizeInches => $composableBuilder(
    column: $table.potSizeInches,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<bool> get hasDrainage => $composableBuilder(
    column: $table.hasDrainage,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get wateringMethod => $composableBuilder(
    column: $table.wateringMethod,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<bool> get mistingSensitive => $composableBuilder(
    column: $table.mistingSensitive,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<bool> get petSafe => $composableBuilder(
    column: $table.petSafe,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get status => $composableBuilder(
    column: $table.status,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get notes => $composableBuilder(
    column: $table.notes,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<DateTime> get createdAt => $composableBuilder(
    column: $table.createdAt,
    builder: (column) => ColumnOrderings(column),
  );

  $$SpacesTableOrderingComposer get spaceId {
    final $$SpacesTableOrderingComposer composer = $composerBuilder(
      composer: this,
      getCurrentColumn: (t) => t.spaceId,
      referencedTable: $db.spaces,
      getReferencedColumn: (t) => t.id,
      builder:
          (
            joinBuilder, {
            $addJoinBuilderToRootComposer,
            $removeJoinBuilderFromRootComposer,
          }) => $$SpacesTableOrderingComposer(
            $db: $db,
            $table: $db.spaces,
            $addJoinBuilderToRootComposer: $addJoinBuilderToRootComposer,
            joinBuilder: joinBuilder,
            $removeJoinBuilderFromRootComposer:
                $removeJoinBuilderFromRootComposer,
          ),
    );
    return composer;
  }

  $$SoilMixesTableOrderingComposer get soilMixId {
    final $$SoilMixesTableOrderingComposer composer = $composerBuilder(
      composer: this,
      getCurrentColumn: (t) => t.soilMixId,
      referencedTable: $db.soilMixes,
      getReferencedColumn: (t) => t.id,
      builder:
          (
            joinBuilder, {
            $addJoinBuilderToRootComposer,
            $removeJoinBuilderFromRootComposer,
          }) => $$SoilMixesTableOrderingComposer(
            $db: $db,
            $table: $db.soilMixes,
            $addJoinBuilderToRootComposer: $addJoinBuilderToRootComposer,
            joinBuilder: joinBuilder,
            $removeJoinBuilderFromRootComposer:
                $removeJoinBuilderFromRootComposer,
          ),
    );
    return composer;
  }
}

class $$PlantsTableAnnotationComposer
    extends Composer<_$AppDatabase, $PlantsTable> {
  $$PlantsTableAnnotationComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  GeneratedColumn<int> get id =>
      $composableBuilder(column: $table.id, builder: (column) => column);

  GeneratedColumn<String> get nickname =>
      $composableBuilder(column: $table.nickname, builder: (column) => column);

  GeneratedColumn<String> get speciesName => $composableBuilder(
    column: $table.speciesName,
    builder: (column) => column,
  );

  GeneratedColumn<String> get coverPhotoPath => $composableBuilder(
    column: $table.coverPhotoPath,
    builder: (column) => column,
  );

  GeneratedColumn<DateTime> get acquiredAt => $composableBuilder(
    column: $table.acquiredAt,
    builder: (column) => column,
  );

  GeneratedColumnWithTypeConverter<PotMaterial, String> get potMaterial =>
      $composableBuilder(
        column: $table.potMaterial,
        builder: (column) => column,
      );

  GeneratedColumn<double> get potSizeInches => $composableBuilder(
    column: $table.potSizeInches,
    builder: (column) => column,
  );

  GeneratedColumn<bool> get hasDrainage => $composableBuilder(
    column: $table.hasDrainage,
    builder: (column) => column,
  );

  GeneratedColumnWithTypeConverter<WateringMethod, String> get wateringMethod =>
      $composableBuilder(
        column: $table.wateringMethod,
        builder: (column) => column,
      );

  GeneratedColumn<bool> get mistingSensitive => $composableBuilder(
    column: $table.mistingSensitive,
    builder: (column) => column,
  );

  GeneratedColumn<bool> get petSafe =>
      $composableBuilder(column: $table.petSafe, builder: (column) => column);

  GeneratedColumnWithTypeConverter<PlantStatus, String> get status =>
      $composableBuilder(column: $table.status, builder: (column) => column);

  GeneratedColumn<String> get notes =>
      $composableBuilder(column: $table.notes, builder: (column) => column);

  GeneratedColumn<DateTime> get createdAt =>
      $composableBuilder(column: $table.createdAt, builder: (column) => column);

  $$SpacesTableAnnotationComposer get spaceId {
    final $$SpacesTableAnnotationComposer composer = $composerBuilder(
      composer: this,
      getCurrentColumn: (t) => t.spaceId,
      referencedTable: $db.spaces,
      getReferencedColumn: (t) => t.id,
      builder:
          (
            joinBuilder, {
            $addJoinBuilderToRootComposer,
            $removeJoinBuilderFromRootComposer,
          }) => $$SpacesTableAnnotationComposer(
            $db: $db,
            $table: $db.spaces,
            $addJoinBuilderToRootComposer: $addJoinBuilderToRootComposer,
            joinBuilder: joinBuilder,
            $removeJoinBuilderFromRootComposer:
                $removeJoinBuilderFromRootComposer,
          ),
    );
    return composer;
  }

  $$SoilMixesTableAnnotationComposer get soilMixId {
    final $$SoilMixesTableAnnotationComposer composer = $composerBuilder(
      composer: this,
      getCurrentColumn: (t) => t.soilMixId,
      referencedTable: $db.soilMixes,
      getReferencedColumn: (t) => t.id,
      builder:
          (
            joinBuilder, {
            $addJoinBuilderToRootComposer,
            $removeJoinBuilderFromRootComposer,
          }) => $$SoilMixesTableAnnotationComposer(
            $db: $db,
            $table: $db.soilMixes,
            $addJoinBuilderToRootComposer: $addJoinBuilderToRootComposer,
            joinBuilder: joinBuilder,
            $removeJoinBuilderFromRootComposer:
                $removeJoinBuilderFromRootComposer,
          ),
    );
    return composer;
  }

  Expression<T> careSchedulesRefs<T extends Object>(
    Expression<T> Function($$CareSchedulesTableAnnotationComposer a) f,
  ) {
    final $$CareSchedulesTableAnnotationComposer composer = $composerBuilder(
      composer: this,
      getCurrentColumn: (t) => t.id,
      referencedTable: $db.careSchedules,
      getReferencedColumn: (t) => t.plantId,
      builder:
          (
            joinBuilder, {
            $addJoinBuilderToRootComposer,
            $removeJoinBuilderFromRootComposer,
          }) => $$CareSchedulesTableAnnotationComposer(
            $db: $db,
            $table: $db.careSchedules,
            $addJoinBuilderToRootComposer: $addJoinBuilderToRootComposer,
            joinBuilder: joinBuilder,
            $removeJoinBuilderFromRootComposer:
                $removeJoinBuilderFromRootComposer,
          ),
    );
    return f(composer);
  }

  Expression<T> careLogsRefs<T extends Object>(
    Expression<T> Function($$CareLogsTableAnnotationComposer a) f,
  ) {
    final $$CareLogsTableAnnotationComposer composer = $composerBuilder(
      composer: this,
      getCurrentColumn: (t) => t.id,
      referencedTable: $db.careLogs,
      getReferencedColumn: (t) => t.plantId,
      builder:
          (
            joinBuilder, {
            $addJoinBuilderToRootComposer,
            $removeJoinBuilderFromRootComposer,
          }) => $$CareLogsTableAnnotationComposer(
            $db: $db,
            $table: $db.careLogs,
            $addJoinBuilderToRootComposer: $addJoinBuilderToRootComposer,
            joinBuilder: joinBuilder,
            $removeJoinBuilderFromRootComposer:
                $removeJoinBuilderFromRootComposer,
          ),
    );
    return f(composer);
  }

  Expression<T> growthPhotosRefs<T extends Object>(
    Expression<T> Function($$GrowthPhotosTableAnnotationComposer a) f,
  ) {
    final $$GrowthPhotosTableAnnotationComposer composer = $composerBuilder(
      composer: this,
      getCurrentColumn: (t) => t.id,
      referencedTable: $db.growthPhotos,
      getReferencedColumn: (t) => t.plantId,
      builder:
          (
            joinBuilder, {
            $addJoinBuilderToRootComposer,
            $removeJoinBuilderFromRootComposer,
          }) => $$GrowthPhotosTableAnnotationComposer(
            $db: $db,
            $table: $db.growthPhotos,
            $addJoinBuilderToRootComposer: $addJoinBuilderToRootComposer,
            joinBuilder: joinBuilder,
            $removeJoinBuilderFromRootComposer:
                $removeJoinBuilderFromRootComposer,
          ),
    );
    return f(composer);
  }

  Expression<T> propagationsRefs<T extends Object>(
    Expression<T> Function($$PropagationsTableAnnotationComposer a) f,
  ) {
    final $$PropagationsTableAnnotationComposer composer = $composerBuilder(
      composer: this,
      getCurrentColumn: (t) => t.id,
      referencedTable: $db.propagations,
      getReferencedColumn: (t) => t.parentPlantId,
      builder:
          (
            joinBuilder, {
            $addJoinBuilderToRootComposer,
            $removeJoinBuilderFromRootComposer,
          }) => $$PropagationsTableAnnotationComposer(
            $db: $db,
            $table: $db.propagations,
            $addJoinBuilderToRootComposer: $addJoinBuilderToRootComposer,
            joinBuilder: joinBuilder,
            $removeJoinBuilderFromRootComposer:
                $removeJoinBuilderFromRootComposer,
          ),
    );
    return f(composer);
  }

  Expression<T> healthDiagnosesRefs<T extends Object>(
    Expression<T> Function($$HealthDiagnosesTableAnnotationComposer a) f,
  ) {
    final $$HealthDiagnosesTableAnnotationComposer composer = $composerBuilder(
      composer: this,
      getCurrentColumn: (t) => t.id,
      referencedTable: $db.healthDiagnoses,
      getReferencedColumn: (t) => t.plantId,
      builder:
          (
            joinBuilder, {
            $addJoinBuilderToRootComposer,
            $removeJoinBuilderFromRootComposer,
          }) => $$HealthDiagnosesTableAnnotationComposer(
            $db: $db,
            $table: $db.healthDiagnoses,
            $addJoinBuilderToRootComposer: $addJoinBuilderToRootComposer,
            joinBuilder: joinBuilder,
            $removeJoinBuilderFromRootComposer:
                $removeJoinBuilderFromRootComposer,
          ),
    );
    return f(composer);
  }
}

class $$PlantsTableTableManager
    extends
        RootTableManager<
          _$AppDatabase,
          $PlantsTable,
          Plant,
          $$PlantsTableFilterComposer,
          $$PlantsTableOrderingComposer,
          $$PlantsTableAnnotationComposer,
          $$PlantsTableCreateCompanionBuilder,
          $$PlantsTableUpdateCompanionBuilder,
          (Plant, $$PlantsTableReferences),
          Plant,
          PrefetchHooks Function({
            bool spaceId,
            bool soilMixId,
            bool careSchedulesRefs,
            bool careLogsRefs,
            bool growthPhotosRefs,
            bool propagationsRefs,
            bool healthDiagnosesRefs,
          })
        > {
  $$PlantsTableTableManager(_$AppDatabase db, $PlantsTable table)
    : super(
        TableManagerState(
          db: db,
          table: table,
          createFilteringComposer: () =>
              $$PlantsTableFilterComposer($db: db, $table: table),
          createOrderingComposer: () =>
              $$PlantsTableOrderingComposer($db: db, $table: table),
          createComputedFieldComposer: () =>
              $$PlantsTableAnnotationComposer($db: db, $table: table),
          updateCompanionCallback:
              ({
                Value<int> id = const Value.absent(),
                Value<int> spaceId = const Value.absent(),
                Value<int?> soilMixId = const Value.absent(),
                Value<String> nickname = const Value.absent(),
                Value<String> speciesName = const Value.absent(),
                Value<String?> coverPhotoPath = const Value.absent(),
                Value<DateTime?> acquiredAt = const Value.absent(),
                Value<PotMaterial> potMaterial = const Value.absent(),
                Value<double?> potSizeInches = const Value.absent(),
                Value<bool> hasDrainage = const Value.absent(),
                Value<WateringMethod> wateringMethod = const Value.absent(),
                Value<bool> mistingSensitive = const Value.absent(),
                Value<bool?> petSafe = const Value.absent(),
                Value<PlantStatus> status = const Value.absent(),
                Value<String?> notes = const Value.absent(),
                Value<DateTime> createdAt = const Value.absent(),
              }) => PlantsCompanion(
                id: id,
                spaceId: spaceId,
                soilMixId: soilMixId,
                nickname: nickname,
                speciesName: speciesName,
                coverPhotoPath: coverPhotoPath,
                acquiredAt: acquiredAt,
                potMaterial: potMaterial,
                potSizeInches: potSizeInches,
                hasDrainage: hasDrainage,
                wateringMethod: wateringMethod,
                mistingSensitive: mistingSensitive,
                petSafe: petSafe,
                status: status,
                notes: notes,
                createdAt: createdAt,
              ),
          createCompanionCallback:
              ({
                Value<int> id = const Value.absent(),
                required int spaceId,
                Value<int?> soilMixId = const Value.absent(),
                required String nickname,
                required String speciesName,
                Value<String?> coverPhotoPath = const Value.absent(),
                Value<DateTime?> acquiredAt = const Value.absent(),
                required PotMaterial potMaterial,
                Value<double?> potSizeInches = const Value.absent(),
                Value<bool> hasDrainage = const Value.absent(),
                required WateringMethod wateringMethod,
                Value<bool> mistingSensitive = const Value.absent(),
                Value<bool?> petSafe = const Value.absent(),
                Value<PlantStatus> status = const Value.absent(),
                Value<String?> notes = const Value.absent(),
                Value<DateTime> createdAt = const Value.absent(),
              }) => PlantsCompanion.insert(
                id: id,
                spaceId: spaceId,
                soilMixId: soilMixId,
                nickname: nickname,
                speciesName: speciesName,
                coverPhotoPath: coverPhotoPath,
                acquiredAt: acquiredAt,
                potMaterial: potMaterial,
                potSizeInches: potSizeInches,
                hasDrainage: hasDrainage,
                wateringMethod: wateringMethod,
                mistingSensitive: mistingSensitive,
                petSafe: petSafe,
                status: status,
                notes: notes,
                createdAt: createdAt,
              ),
          withReferenceMapper: (p0) => p0
              .map(
                (e) => (
                  e.readTable<$PlantsTable, Plant>(table),
                  $$PlantsTableReferences(db, table, e),
                ),
              )
              .toList(),
          prefetchHooksCallback:
              ({
                spaceId = false,
                soilMixId = false,
                careSchedulesRefs = false,
                careLogsRefs = false,
                growthPhotosRefs = false,
                propagationsRefs = false,
                healthDiagnosesRefs = false,
              }) {
                return PrefetchHooks(
                  db: db,
                  explicitlyWatchedTables: [
                    if (careSchedulesRefs) db.careSchedules,
                    if (careLogsRefs) db.careLogs,
                    if (growthPhotosRefs) db.growthPhotos,
                    if (propagationsRefs) db.propagations,
                    if (healthDiagnosesRefs) db.healthDiagnoses,
                  ],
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
                        if (spaceId) {
                          state = state.withJoin(
                            currentTable: table,
                            currentColumn: table.spaceId,
                            referencedTable: $$PlantsTableReferences
                                ._spaceIdTable(db),
                            referencedColumn: $$PlantsTableReferences
                                ._spaceIdTable(db)
                                .id,
                          ) as T;
                        }
                        if (soilMixId) {
                          state = state.withJoin(
                            currentTable: table,
                            currentColumn: table.soilMixId,
                            referencedTable: $$PlantsTableReferences
                                ._soilMixIdTable(db),
                            referencedColumn: $$PlantsTableReferences
                                ._soilMixIdTable(db)
                                .id,
                          ) as T;
                        }

                        return state;
                      },
                  getPrefetchedDataCallback: (items) async {
                    return [
                      if (careSchedulesRefs)
                        await $_getPrefetchedDataByColumns<
                          Plant,
                          $PlantsTable,
                          CareSchedule,
                          $CareSchedulesTable
                        >(
                          currentTable: table,
                          referencedTable: $$PlantsTableReferences
                              ._careSchedulesRefsTable(db),
                          managerFromTypedResult: (p0) =>
                              $$PlantsTableReferences(
                                db,
                                table,
                                p0,
                              ).careSchedulesRefs,
                          currentColumn: 'id',
                          referencedColumn: 'plant_id',
                          typedResults: items,
                        ),
                      if (careLogsRefs)
                        await $_getPrefetchedDataByColumns<
                          Plant,
                          $PlantsTable,
                          CareLog,
                          $CareLogsTable
                        >(
                          currentTable: table,
                          referencedTable: $$PlantsTableReferences
                              ._careLogsRefsTable(db),
                          managerFromTypedResult: (p0) =>
                              $$PlantsTableReferences(
                                db,
                                table,
                                p0,
                              ).careLogsRefs,
                          currentColumn: 'id',
                          referencedColumn: 'plant_id',
                          typedResults: items,
                        ),
                      if (growthPhotosRefs)
                        await $_getPrefetchedDataByColumns<
                          Plant,
                          $PlantsTable,
                          GrowthPhoto,
                          $GrowthPhotosTable
                        >(
                          currentTable: table,
                          referencedTable: $$PlantsTableReferences
                              ._growthPhotosRefsTable(db),
                          managerFromTypedResult: (p0) =>
                              $$PlantsTableReferences(
                                db,
                                table,
                                p0,
                              ).growthPhotosRefs,
                          currentColumn: 'id',
                          referencedColumn: 'plant_id',
                          typedResults: items,
                        ),
                      if (propagationsRefs)
                        await $_getPrefetchedDataByColumns<
                          Plant,
                          $PlantsTable,
                          Propagation,
                          $PropagationsTable
                        >(
                          currentTable: table,
                          referencedTable: $$PlantsTableReferences
                              ._propagationsRefsTable(db),
                          managerFromTypedResult: (p0) =>
                              $$PlantsTableReferences(
                                db,
                                table,
                                p0,
                              ).propagationsRefs,
                          currentColumn: 'id',
                          referencedColumn: 'parent_plant_id',
                          typedResults: items,
                        ),
                      if (healthDiagnosesRefs)
                        await $_getPrefetchedDataByColumns<
                          Plant,
                          $PlantsTable,
                          HealthDiagnose,
                          $HealthDiagnosesTable
                        >(
                          currentTable: table,
                          referencedTable: $$PlantsTableReferences
                              ._healthDiagnosesRefsTable(db),
                          managerFromTypedResult: (p0) =>
                              $$PlantsTableReferences(
                                db,
                                table,
                                p0,
                              ).healthDiagnosesRefs,
                          currentColumn: 'id',
                          referencedColumn: 'plant_id',
                          typedResults: items,
                        ),
                    ];
                  },
                );
              },
        ),
      );
}

typedef $$PlantsTableProcessedTableManager =
    ProcessedTableManager<
      _$AppDatabase,
      $PlantsTable,
      Plant,
      $$PlantsTableFilterComposer,
      $$PlantsTableOrderingComposer,
      $$PlantsTableAnnotationComposer,
      $$PlantsTableCreateCompanionBuilder,
      $$PlantsTableUpdateCompanionBuilder,
      (Plant, $$PlantsTableReferences),
      Plant,
      PrefetchHooks Function({
        bool spaceId,
        bool soilMixId,
        bool careSchedulesRefs,
        bool careLogsRefs,
        bool growthPhotosRefs,
        bool propagationsRefs,
        bool healthDiagnosesRefs,
      })
    >;
typedef $$CareSchedulesTableCreateCompanionBuilder =
    CareSchedulesCompanion Function({
      Value<int> id,
      required int plantId,
      required CareTaskType taskType,
      required int intervalDays,
      Value<bool> adaptiveEnabled,
      required DateTime nextDueAt,
      Value<DateTime?> lastCompletedAt,
      Value<int> snoozeCountCurrentCycle,
      Value<int> consecutiveSnoozeCycles,
      Value<int?> fertilizerId,
      Value<String?> customNote,
      Value<bool> isActive,
    });
typedef $$CareSchedulesTableUpdateCompanionBuilder =
    CareSchedulesCompanion Function({
      Value<int> id,
      Value<int> plantId,
      Value<CareTaskType> taskType,
      Value<int> intervalDays,
      Value<bool> adaptiveEnabled,
      Value<DateTime> nextDueAt,
      Value<DateTime?> lastCompletedAt,
      Value<int> snoozeCountCurrentCycle,
      Value<int> consecutiveSnoozeCycles,
      Value<int?> fertilizerId,
      Value<String?> customNote,
      Value<bool> isActive,
    });

final class $$CareSchedulesTableReferences
    extends BaseReferences<_$AppDatabase, $CareSchedulesTable, CareSchedule> {
  $$CareSchedulesTableReferences(
    super.$_db,
    super.$_table,
    super.$_typedResult,
  );

  static $PlantsTable _plantIdTable(_$AppDatabase db) =>
      db.plants.createAlias('care_schedules__plant_id__plants__id');

  $$PlantsTableProcessedTableManager get plantId {
    final $_column = $_itemColumn<int>('plant_id')!;

    final manager = $$PlantsTableTableManager(
      $_db,
      $_db.plants,
    ).filter((f) => f.id.sqlEquals($_column));
    final item = $_typedResult.readTableOrNull(_plantIdTable($_db));
    if (item == null) return manager;
    return ProcessedTableManager(
      manager.$state.copyWith(prefetchedData: [item]),
    );
  }

  static $FertilizersTable _fertilizerIdTable(_$AppDatabase db) => db
      .fertilizers
      .createAlias('care_schedules__fertilizer_id__fertilizers__id');

  $$FertilizersTableProcessedTableManager? get fertilizerId {
    final $_column = $_itemColumn<int>('fertilizer_id');
    if ($_column == null) return null;
    final manager = $$FertilizersTableTableManager(
      $_db,
      $_db.fertilizers,
    ).filter((f) => f.id.sqlEquals($_column));
    final item = $_typedResult.readTableOrNull(_fertilizerIdTable($_db));
    if (item == null) return manager;
    return ProcessedTableManager(
      manager.$state.copyWith(prefetchedData: [item]),
    );
  }

  static MultiTypedResultKey<$CareLogsTable, List<CareLog>> _careLogsRefsTable(
    _$AppDatabase db,
  ) => MultiTypedResultKey.fromTable(
    db.careLogs,
    aliasName: 'care_schedules__id__care_logs__schedule_id',
  );

  $$CareLogsTableProcessedTableManager get careLogsRefs {
    final manager = $$CareLogsTableTableManager(
      $_db,
      $_db.careLogs,
    ).filter((f) => f.scheduleId.id.sqlEquals($_itemColumn<int>('id')!));

    final cache = $_typedResult.readTableOrNull(_careLogsRefsTable($_db));
    return ProcessedTableManager(
      manager.$state.copyWith(prefetchedData: cache),
    );
  }
}

class $$CareSchedulesTableFilterComposer
    extends Composer<_$AppDatabase, $CareSchedulesTable> {
  $$CareSchedulesTableFilterComposer({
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

  ColumnWithTypeConverterFilters<CareTaskType, CareTaskType, String>
  get taskType => $composableBuilder(
    column: $table.taskType,
    builder: (column) => ColumnWithTypeConverterFilters(column),
  );

  ColumnFilters<int> get intervalDays => $composableBuilder(
    column: $table.intervalDays,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<bool> get adaptiveEnabled => $composableBuilder(
    column: $table.adaptiveEnabled,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<DateTime> get nextDueAt => $composableBuilder(
    column: $table.nextDueAt,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<DateTime> get lastCompletedAt => $composableBuilder(
    column: $table.lastCompletedAt,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<int> get snoozeCountCurrentCycle => $composableBuilder(
    column: $table.snoozeCountCurrentCycle,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<int> get consecutiveSnoozeCycles => $composableBuilder(
    column: $table.consecutiveSnoozeCycles,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get customNote => $composableBuilder(
    column: $table.customNote,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<bool> get isActive => $composableBuilder(
    column: $table.isActive,
    builder: (column) => ColumnFilters(column),
  );

  $$PlantsTableFilterComposer get plantId {
    final $$PlantsTableFilterComposer composer = $composerBuilder(
      composer: this,
      getCurrentColumn: (t) => t.plantId,
      referencedTable: $db.plants,
      getReferencedColumn: (t) => t.id,
      builder:
          (
            joinBuilder, {
            $addJoinBuilderToRootComposer,
            $removeJoinBuilderFromRootComposer,
          }) => $$PlantsTableFilterComposer(
            $db: $db,
            $table: $db.plants,
            $addJoinBuilderToRootComposer: $addJoinBuilderToRootComposer,
            joinBuilder: joinBuilder,
            $removeJoinBuilderFromRootComposer:
                $removeJoinBuilderFromRootComposer,
          ),
    );
    return composer;
  }

  $$FertilizersTableFilterComposer get fertilizerId {
    final $$FertilizersTableFilterComposer composer = $composerBuilder(
      composer: this,
      getCurrentColumn: (t) => t.fertilizerId,
      referencedTable: $db.fertilizers,
      getReferencedColumn: (t) => t.id,
      builder:
          (
            joinBuilder, {
            $addJoinBuilderToRootComposer,
            $removeJoinBuilderFromRootComposer,
          }) => $$FertilizersTableFilterComposer(
            $db: $db,
            $table: $db.fertilizers,
            $addJoinBuilderToRootComposer: $addJoinBuilderToRootComposer,
            joinBuilder: joinBuilder,
            $removeJoinBuilderFromRootComposer:
                $removeJoinBuilderFromRootComposer,
          ),
    );
    return composer;
  }

  Expression<bool> careLogsRefs(
    Expression<bool> Function($$CareLogsTableFilterComposer f) f,
  ) {
    final $$CareLogsTableFilterComposer composer = $composerBuilder(
      composer: this,
      getCurrentColumn: (t) => t.id,
      referencedTable: $db.careLogs,
      getReferencedColumn: (t) => t.scheduleId,
      builder:
          (
            joinBuilder, {
            $addJoinBuilderToRootComposer,
            $removeJoinBuilderFromRootComposer,
          }) => $$CareLogsTableFilterComposer(
            $db: $db,
            $table: $db.careLogs,
            $addJoinBuilderToRootComposer: $addJoinBuilderToRootComposer,
            joinBuilder: joinBuilder,
            $removeJoinBuilderFromRootComposer:
                $removeJoinBuilderFromRootComposer,
          ),
    );
    return f(composer);
  }
}

class $$CareSchedulesTableOrderingComposer
    extends Composer<_$AppDatabase, $CareSchedulesTable> {
  $$CareSchedulesTableOrderingComposer({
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

  ColumnOrderings<String> get taskType => $composableBuilder(
    column: $table.taskType,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<int> get intervalDays => $composableBuilder(
    column: $table.intervalDays,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<bool> get adaptiveEnabled => $composableBuilder(
    column: $table.adaptiveEnabled,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<DateTime> get nextDueAt => $composableBuilder(
    column: $table.nextDueAt,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<DateTime> get lastCompletedAt => $composableBuilder(
    column: $table.lastCompletedAt,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<int> get snoozeCountCurrentCycle => $composableBuilder(
    column: $table.snoozeCountCurrentCycle,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<int> get consecutiveSnoozeCycles => $composableBuilder(
    column: $table.consecutiveSnoozeCycles,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get customNote => $composableBuilder(
    column: $table.customNote,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<bool> get isActive => $composableBuilder(
    column: $table.isActive,
    builder: (column) => ColumnOrderings(column),
  );

  $$PlantsTableOrderingComposer get plantId {
    final $$PlantsTableOrderingComposer composer = $composerBuilder(
      composer: this,
      getCurrentColumn: (t) => t.plantId,
      referencedTable: $db.plants,
      getReferencedColumn: (t) => t.id,
      builder:
          (
            joinBuilder, {
            $addJoinBuilderToRootComposer,
            $removeJoinBuilderFromRootComposer,
          }) => $$PlantsTableOrderingComposer(
            $db: $db,
            $table: $db.plants,
            $addJoinBuilderToRootComposer: $addJoinBuilderToRootComposer,
            joinBuilder: joinBuilder,
            $removeJoinBuilderFromRootComposer:
                $removeJoinBuilderFromRootComposer,
          ),
    );
    return composer;
  }

  $$FertilizersTableOrderingComposer get fertilizerId {
    final $$FertilizersTableOrderingComposer composer = $composerBuilder(
      composer: this,
      getCurrentColumn: (t) => t.fertilizerId,
      referencedTable: $db.fertilizers,
      getReferencedColumn: (t) => t.id,
      builder:
          (
            joinBuilder, {
            $addJoinBuilderToRootComposer,
            $removeJoinBuilderFromRootComposer,
          }) => $$FertilizersTableOrderingComposer(
            $db: $db,
            $table: $db.fertilizers,
            $addJoinBuilderToRootComposer: $addJoinBuilderToRootComposer,
            joinBuilder: joinBuilder,
            $removeJoinBuilderFromRootComposer:
                $removeJoinBuilderFromRootComposer,
          ),
    );
    return composer;
  }
}

class $$CareSchedulesTableAnnotationComposer
    extends Composer<_$AppDatabase, $CareSchedulesTable> {
  $$CareSchedulesTableAnnotationComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  GeneratedColumn<int> get id =>
      $composableBuilder(column: $table.id, builder: (column) => column);

  GeneratedColumnWithTypeConverter<CareTaskType, String> get taskType =>
      $composableBuilder(column: $table.taskType, builder: (column) => column);

  GeneratedColumn<int> get intervalDays => $composableBuilder(
    column: $table.intervalDays,
    builder: (column) => column,
  );

  GeneratedColumn<bool> get adaptiveEnabled => $composableBuilder(
    column: $table.adaptiveEnabled,
    builder: (column) => column,
  );

  GeneratedColumn<DateTime> get nextDueAt =>
      $composableBuilder(column: $table.nextDueAt, builder: (column) => column);

  GeneratedColumn<DateTime> get lastCompletedAt => $composableBuilder(
    column: $table.lastCompletedAt,
    builder: (column) => column,
  );

  GeneratedColumn<int> get snoozeCountCurrentCycle => $composableBuilder(
    column: $table.snoozeCountCurrentCycle,
    builder: (column) => column,
  );

  GeneratedColumn<int> get consecutiveSnoozeCycles => $composableBuilder(
    column: $table.consecutiveSnoozeCycles,
    builder: (column) => column,
  );

  GeneratedColumn<String> get customNote => $composableBuilder(
    column: $table.customNote,
    builder: (column) => column,
  );

  GeneratedColumn<bool> get isActive =>
      $composableBuilder(column: $table.isActive, builder: (column) => column);

  $$PlantsTableAnnotationComposer get plantId {
    final $$PlantsTableAnnotationComposer composer = $composerBuilder(
      composer: this,
      getCurrentColumn: (t) => t.plantId,
      referencedTable: $db.plants,
      getReferencedColumn: (t) => t.id,
      builder:
          (
            joinBuilder, {
            $addJoinBuilderToRootComposer,
            $removeJoinBuilderFromRootComposer,
          }) => $$PlantsTableAnnotationComposer(
            $db: $db,
            $table: $db.plants,
            $addJoinBuilderToRootComposer: $addJoinBuilderToRootComposer,
            joinBuilder: joinBuilder,
            $removeJoinBuilderFromRootComposer:
                $removeJoinBuilderFromRootComposer,
          ),
    );
    return composer;
  }

  $$FertilizersTableAnnotationComposer get fertilizerId {
    final $$FertilizersTableAnnotationComposer composer = $composerBuilder(
      composer: this,
      getCurrentColumn: (t) => t.fertilizerId,
      referencedTable: $db.fertilizers,
      getReferencedColumn: (t) => t.id,
      builder:
          (
            joinBuilder, {
            $addJoinBuilderToRootComposer,
            $removeJoinBuilderFromRootComposer,
          }) => $$FertilizersTableAnnotationComposer(
            $db: $db,
            $table: $db.fertilizers,
            $addJoinBuilderToRootComposer: $addJoinBuilderToRootComposer,
            joinBuilder: joinBuilder,
            $removeJoinBuilderFromRootComposer:
                $removeJoinBuilderFromRootComposer,
          ),
    );
    return composer;
  }

  Expression<T> careLogsRefs<T extends Object>(
    Expression<T> Function($$CareLogsTableAnnotationComposer a) f,
  ) {
    final $$CareLogsTableAnnotationComposer composer = $composerBuilder(
      composer: this,
      getCurrentColumn: (t) => t.id,
      referencedTable: $db.careLogs,
      getReferencedColumn: (t) => t.scheduleId,
      builder:
          (
            joinBuilder, {
            $addJoinBuilderToRootComposer,
            $removeJoinBuilderFromRootComposer,
          }) => $$CareLogsTableAnnotationComposer(
            $db: $db,
            $table: $db.careLogs,
            $addJoinBuilderToRootComposer: $addJoinBuilderToRootComposer,
            joinBuilder: joinBuilder,
            $removeJoinBuilderFromRootComposer:
                $removeJoinBuilderFromRootComposer,
          ),
    );
    return f(composer);
  }
}

class $$CareSchedulesTableTableManager
    extends
        RootTableManager<
          _$AppDatabase,
          $CareSchedulesTable,
          CareSchedule,
          $$CareSchedulesTableFilterComposer,
          $$CareSchedulesTableOrderingComposer,
          $$CareSchedulesTableAnnotationComposer,
          $$CareSchedulesTableCreateCompanionBuilder,
          $$CareSchedulesTableUpdateCompanionBuilder,
          (CareSchedule, $$CareSchedulesTableReferences),
          CareSchedule,
          PrefetchHooks Function({
            bool plantId,
            bool fertilizerId,
            bool careLogsRefs,
          })
        > {
  $$CareSchedulesTableTableManager(_$AppDatabase db, $CareSchedulesTable table)
    : super(
        TableManagerState(
          db: db,
          table: table,
          createFilteringComposer: () =>
              $$CareSchedulesTableFilterComposer($db: db, $table: table),
          createOrderingComposer: () =>
              $$CareSchedulesTableOrderingComposer($db: db, $table: table),
          createComputedFieldComposer: () =>
              $$CareSchedulesTableAnnotationComposer($db: db, $table: table),
          updateCompanionCallback:
              ({
                Value<int> id = const Value.absent(),
                Value<int> plantId = const Value.absent(),
                Value<CareTaskType> taskType = const Value.absent(),
                Value<int> intervalDays = const Value.absent(),
                Value<bool> adaptiveEnabled = const Value.absent(),
                Value<DateTime> nextDueAt = const Value.absent(),
                Value<DateTime?> lastCompletedAt = const Value.absent(),
                Value<int> snoozeCountCurrentCycle = const Value.absent(),
                Value<int> consecutiveSnoozeCycles = const Value.absent(),
                Value<int?> fertilizerId = const Value.absent(),
                Value<String?> customNote = const Value.absent(),
                Value<bool> isActive = const Value.absent(),
              }) => CareSchedulesCompanion(
                id: id,
                plantId: plantId,
                taskType: taskType,
                intervalDays: intervalDays,
                adaptiveEnabled: adaptiveEnabled,
                nextDueAt: nextDueAt,
                lastCompletedAt: lastCompletedAt,
                snoozeCountCurrentCycle: snoozeCountCurrentCycle,
                consecutiveSnoozeCycles: consecutiveSnoozeCycles,
                fertilizerId: fertilizerId,
                customNote: customNote,
                isActive: isActive,
              ),
          createCompanionCallback:
              ({
                Value<int> id = const Value.absent(),
                required int plantId,
                required CareTaskType taskType,
                required int intervalDays,
                Value<bool> adaptiveEnabled = const Value.absent(),
                required DateTime nextDueAt,
                Value<DateTime?> lastCompletedAt = const Value.absent(),
                Value<int> snoozeCountCurrentCycle = const Value.absent(),
                Value<int> consecutiveSnoozeCycles = const Value.absent(),
                Value<int?> fertilizerId = const Value.absent(),
                Value<String?> customNote = const Value.absent(),
                Value<bool> isActive = const Value.absent(),
              }) => CareSchedulesCompanion.insert(
                id: id,
                plantId: plantId,
                taskType: taskType,
                intervalDays: intervalDays,
                adaptiveEnabled: adaptiveEnabled,
                nextDueAt: nextDueAt,
                lastCompletedAt: lastCompletedAt,
                snoozeCountCurrentCycle: snoozeCountCurrentCycle,
                consecutiveSnoozeCycles: consecutiveSnoozeCycles,
                fertilizerId: fertilizerId,
                customNote: customNote,
                isActive: isActive,
              ),
          withReferenceMapper: (p0) => p0
              .map(
                (e) => (
                  e.readTable<$CareSchedulesTable, CareSchedule>(table),
                  $$CareSchedulesTableReferences(db, table, e),
                ),
              )
              .toList(),
          prefetchHooksCallback:
              ({plantId = false, fertilizerId = false, careLogsRefs = false}) {
                return PrefetchHooks(
                  db: db,
                  explicitlyWatchedTables: [if (careLogsRefs) db.careLogs],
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
                        if (plantId) {
                          state = state.withJoin(
                            currentTable: table,
                            currentColumn: table.plantId,
                            referencedTable: $$CareSchedulesTableReferences
                                ._plantIdTable(db),
                            referencedColumn: $$CareSchedulesTableReferences
                                ._plantIdTable(db)
                                .id,
                          ) as T;
                        }
                        if (fertilizerId) {
                          state = state.withJoin(
                            currentTable: table,
                            currentColumn: table.fertilizerId,
                            referencedTable: $$CareSchedulesTableReferences
                                ._fertilizerIdTable(db),
                            referencedColumn: $$CareSchedulesTableReferences
                                ._fertilizerIdTable(db)
                                .id,
                          ) as T;
                        }

                        return state;
                      },
                  getPrefetchedDataCallback: (items) async {
                    return [
                      if (careLogsRefs)
                        await $_getPrefetchedDataByColumns<
                          CareSchedule,
                          $CareSchedulesTable,
                          CareLog,
                          $CareLogsTable
                        >(
                          currentTable: table,
                          referencedTable: $$CareSchedulesTableReferences
                              ._careLogsRefsTable(db),
                          managerFromTypedResult: (p0) =>
                              $$CareSchedulesTableReferences(
                                db,
                                table,
                                p0,
                              ).careLogsRefs,
                          currentColumn: 'id',
                          referencedColumn: 'schedule_id',
                          typedResults: items,
                        ),
                    ];
                  },
                );
              },
        ),
      );
}

typedef $$CareSchedulesTableProcessedTableManager =
    ProcessedTableManager<
      _$AppDatabase,
      $CareSchedulesTable,
      CareSchedule,
      $$CareSchedulesTableFilterComposer,
      $$CareSchedulesTableOrderingComposer,
      $$CareSchedulesTableAnnotationComposer,
      $$CareSchedulesTableCreateCompanionBuilder,
      $$CareSchedulesTableUpdateCompanionBuilder,
      (CareSchedule, $$CareSchedulesTableReferences),
      CareSchedule,
      PrefetchHooks Function({
        bool plantId,
        bool fertilizerId,
        bool careLogsRefs,
      })
    >;
typedef $$CareLogsTableCreateCompanionBuilder = CareLogsCompanion Function({
  Value<int> id,
  required int plantId,
  Value<int?> scheduleId,
  required CareTaskType taskType,
  required CareLogAction action,
  Value<DateTime> loggedAt,
  Value<int?> fertilizerId,
  Value<String?> dilutionUsed,
  Value<String?> notes,
});
typedef $$CareLogsTableUpdateCompanionBuilder = CareLogsCompanion Function({
  Value<int> id,
  Value<int> plantId,
  Value<int?> scheduleId,
  Value<CareTaskType> taskType,
  Value<CareLogAction> action,
  Value<DateTime> loggedAt,
  Value<int?> fertilizerId,
  Value<String?> dilutionUsed,
  Value<String?> notes,
});

final class $$CareLogsTableReferences
    extends BaseReferences<_$AppDatabase, $CareLogsTable, CareLog> {
  $$CareLogsTableReferences(super.$_db, super.$_table, super.$_typedResult);

  static $PlantsTable _plantIdTable(_$AppDatabase db) =>
      db.plants.createAlias('care_logs__plant_id__plants__id');

  $$PlantsTableProcessedTableManager get plantId {
    final $_column = $_itemColumn<int>('plant_id')!;

    final manager = $$PlantsTableTableManager(
      $_db,
      $_db.plants,
    ).filter((f) => f.id.sqlEquals($_column));
    final item = $_typedResult.readTableOrNull(_plantIdTable($_db));
    if (item == null) return manager;
    return ProcessedTableManager(
      manager.$state.copyWith(prefetchedData: [item]),
    );
  }

  static $CareSchedulesTable _scheduleIdTable(_$AppDatabase db) => db
      .careSchedules
      .createAlias('care_logs__schedule_id__care_schedules__id');

  $$CareSchedulesTableProcessedTableManager? get scheduleId {
    final $_column = $_itemColumn<int>('schedule_id');
    if ($_column == null) return null;
    final manager = $$CareSchedulesTableTableManager(
      $_db,
      $_db.careSchedules,
    ).filter((f) => f.id.sqlEquals($_column));
    final item = $_typedResult.readTableOrNull(_scheduleIdTable($_db));
    if (item == null) return manager;
    return ProcessedTableManager(
      manager.$state.copyWith(prefetchedData: [item]),
    );
  }

  static $FertilizersTable _fertilizerIdTable(_$AppDatabase db) =>
      db.fertilizers.createAlias('care_logs__fertilizer_id__fertilizers__id');

  $$FertilizersTableProcessedTableManager? get fertilizerId {
    final $_column = $_itemColumn<int>('fertilizer_id');
    if ($_column == null) return null;
    final manager = $$FertilizersTableTableManager(
      $_db,
      $_db.fertilizers,
    ).filter((f) => f.id.sqlEquals($_column));
    final item = $_typedResult.readTableOrNull(_fertilizerIdTable($_db));
    if (item == null) return manager;
    return ProcessedTableManager(
      manager.$state.copyWith(prefetchedData: [item]),
    );
  }
}

class $$CareLogsTableFilterComposer
    extends Composer<_$AppDatabase, $CareLogsTable> {
  $$CareLogsTableFilterComposer({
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

  ColumnWithTypeConverterFilters<CareTaskType, CareTaskType, String>
  get taskType => $composableBuilder(
    column: $table.taskType,
    builder: (column) => ColumnWithTypeConverterFilters(column),
  );

  ColumnWithTypeConverterFilters<CareLogAction, CareLogAction, String>
  get action => $composableBuilder(
    column: $table.action,
    builder: (column) => ColumnWithTypeConverterFilters(column),
  );

  ColumnFilters<DateTime> get loggedAt => $composableBuilder(
    column: $table.loggedAt,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get dilutionUsed => $composableBuilder(
    column: $table.dilutionUsed,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get notes => $composableBuilder(
    column: $table.notes,
    builder: (column) => ColumnFilters(column),
  );

  $$PlantsTableFilterComposer get plantId {
    final $$PlantsTableFilterComposer composer = $composerBuilder(
      composer: this,
      getCurrentColumn: (t) => t.plantId,
      referencedTable: $db.plants,
      getReferencedColumn: (t) => t.id,
      builder:
          (
            joinBuilder, {
            $addJoinBuilderToRootComposer,
            $removeJoinBuilderFromRootComposer,
          }) => $$PlantsTableFilterComposer(
            $db: $db,
            $table: $db.plants,
            $addJoinBuilderToRootComposer: $addJoinBuilderToRootComposer,
            joinBuilder: joinBuilder,
            $removeJoinBuilderFromRootComposer:
                $removeJoinBuilderFromRootComposer,
          ),
    );
    return composer;
  }

  $$CareSchedulesTableFilterComposer get scheduleId {
    final $$CareSchedulesTableFilterComposer composer = $composerBuilder(
      composer: this,
      getCurrentColumn: (t) => t.scheduleId,
      referencedTable: $db.careSchedules,
      getReferencedColumn: (t) => t.id,
      builder:
          (
            joinBuilder, {
            $addJoinBuilderToRootComposer,
            $removeJoinBuilderFromRootComposer,
          }) => $$CareSchedulesTableFilterComposer(
            $db: $db,
            $table: $db.careSchedules,
            $addJoinBuilderToRootComposer: $addJoinBuilderToRootComposer,
            joinBuilder: joinBuilder,
            $removeJoinBuilderFromRootComposer:
                $removeJoinBuilderFromRootComposer,
          ),
    );
    return composer;
  }

  $$FertilizersTableFilterComposer get fertilizerId {
    final $$FertilizersTableFilterComposer composer = $composerBuilder(
      composer: this,
      getCurrentColumn: (t) => t.fertilizerId,
      referencedTable: $db.fertilizers,
      getReferencedColumn: (t) => t.id,
      builder:
          (
            joinBuilder, {
            $addJoinBuilderToRootComposer,
            $removeJoinBuilderFromRootComposer,
          }) => $$FertilizersTableFilterComposer(
            $db: $db,
            $table: $db.fertilizers,
            $addJoinBuilderToRootComposer: $addJoinBuilderToRootComposer,
            joinBuilder: joinBuilder,
            $removeJoinBuilderFromRootComposer:
                $removeJoinBuilderFromRootComposer,
          ),
    );
    return composer;
  }
}

class $$CareLogsTableOrderingComposer
    extends Composer<_$AppDatabase, $CareLogsTable> {
  $$CareLogsTableOrderingComposer({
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

  ColumnOrderings<String> get taskType => $composableBuilder(
    column: $table.taskType,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get action => $composableBuilder(
    column: $table.action,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<DateTime> get loggedAt => $composableBuilder(
    column: $table.loggedAt,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get dilutionUsed => $composableBuilder(
    column: $table.dilutionUsed,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get notes => $composableBuilder(
    column: $table.notes,
    builder: (column) => ColumnOrderings(column),
  );

  $$PlantsTableOrderingComposer get plantId {
    final $$PlantsTableOrderingComposer composer = $composerBuilder(
      composer: this,
      getCurrentColumn: (t) => t.plantId,
      referencedTable: $db.plants,
      getReferencedColumn: (t) => t.id,
      builder:
          (
            joinBuilder, {
            $addJoinBuilderToRootComposer,
            $removeJoinBuilderFromRootComposer,
          }) => $$PlantsTableOrderingComposer(
            $db: $db,
            $table: $db.plants,
            $addJoinBuilderToRootComposer: $addJoinBuilderToRootComposer,
            joinBuilder: joinBuilder,
            $removeJoinBuilderFromRootComposer:
                $removeJoinBuilderFromRootComposer,
          ),
    );
    return composer;
  }

  $$CareSchedulesTableOrderingComposer get scheduleId {
    final $$CareSchedulesTableOrderingComposer composer = $composerBuilder(
      composer: this,
      getCurrentColumn: (t) => t.scheduleId,
      referencedTable: $db.careSchedules,
      getReferencedColumn: (t) => t.id,
      builder:
          (
            joinBuilder, {
            $addJoinBuilderToRootComposer,
            $removeJoinBuilderFromRootComposer,
          }) => $$CareSchedulesTableOrderingComposer(
            $db: $db,
            $table: $db.careSchedules,
            $addJoinBuilderToRootComposer: $addJoinBuilderToRootComposer,
            joinBuilder: joinBuilder,
            $removeJoinBuilderFromRootComposer:
                $removeJoinBuilderFromRootComposer,
          ),
    );
    return composer;
  }

  $$FertilizersTableOrderingComposer get fertilizerId {
    final $$FertilizersTableOrderingComposer composer = $composerBuilder(
      composer: this,
      getCurrentColumn: (t) => t.fertilizerId,
      referencedTable: $db.fertilizers,
      getReferencedColumn: (t) => t.id,
      builder:
          (
            joinBuilder, {
            $addJoinBuilderToRootComposer,
            $removeJoinBuilderFromRootComposer,
          }) => $$FertilizersTableOrderingComposer(
            $db: $db,
            $table: $db.fertilizers,
            $addJoinBuilderToRootComposer: $addJoinBuilderToRootComposer,
            joinBuilder: joinBuilder,
            $removeJoinBuilderFromRootComposer:
                $removeJoinBuilderFromRootComposer,
          ),
    );
    return composer;
  }
}

class $$CareLogsTableAnnotationComposer
    extends Composer<_$AppDatabase, $CareLogsTable> {
  $$CareLogsTableAnnotationComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  GeneratedColumn<int> get id =>
      $composableBuilder(column: $table.id, builder: (column) => column);

  GeneratedColumnWithTypeConverter<CareTaskType, String> get taskType =>
      $composableBuilder(column: $table.taskType, builder: (column) => column);

  GeneratedColumnWithTypeConverter<CareLogAction, String> get action =>
      $composableBuilder(column: $table.action, builder: (column) => column);

  GeneratedColumn<DateTime> get loggedAt =>
      $composableBuilder(column: $table.loggedAt, builder: (column) => column);

  GeneratedColumn<String> get dilutionUsed => $composableBuilder(
    column: $table.dilutionUsed,
    builder: (column) => column,
  );

  GeneratedColumn<String> get notes =>
      $composableBuilder(column: $table.notes, builder: (column) => column);

  $$PlantsTableAnnotationComposer get plantId {
    final $$PlantsTableAnnotationComposer composer = $composerBuilder(
      composer: this,
      getCurrentColumn: (t) => t.plantId,
      referencedTable: $db.plants,
      getReferencedColumn: (t) => t.id,
      builder:
          (
            joinBuilder, {
            $addJoinBuilderToRootComposer,
            $removeJoinBuilderFromRootComposer,
          }) => $$PlantsTableAnnotationComposer(
            $db: $db,
            $table: $db.plants,
            $addJoinBuilderToRootComposer: $addJoinBuilderToRootComposer,
            joinBuilder: joinBuilder,
            $removeJoinBuilderFromRootComposer:
                $removeJoinBuilderFromRootComposer,
          ),
    );
    return composer;
  }

  $$CareSchedulesTableAnnotationComposer get scheduleId {
    final $$CareSchedulesTableAnnotationComposer composer = $composerBuilder(
      composer: this,
      getCurrentColumn: (t) => t.scheduleId,
      referencedTable: $db.careSchedules,
      getReferencedColumn: (t) => t.id,
      builder:
          (
            joinBuilder, {
            $addJoinBuilderToRootComposer,
            $removeJoinBuilderFromRootComposer,
          }) => $$CareSchedulesTableAnnotationComposer(
            $db: $db,
            $table: $db.careSchedules,
            $addJoinBuilderToRootComposer: $addJoinBuilderToRootComposer,
            joinBuilder: joinBuilder,
            $removeJoinBuilderFromRootComposer:
                $removeJoinBuilderFromRootComposer,
          ),
    );
    return composer;
  }

  $$FertilizersTableAnnotationComposer get fertilizerId {
    final $$FertilizersTableAnnotationComposer composer = $composerBuilder(
      composer: this,
      getCurrentColumn: (t) => t.fertilizerId,
      referencedTable: $db.fertilizers,
      getReferencedColumn: (t) => t.id,
      builder:
          (
            joinBuilder, {
            $addJoinBuilderToRootComposer,
            $removeJoinBuilderFromRootComposer,
          }) => $$FertilizersTableAnnotationComposer(
            $db: $db,
            $table: $db.fertilizers,
            $addJoinBuilderToRootComposer: $addJoinBuilderToRootComposer,
            joinBuilder: joinBuilder,
            $removeJoinBuilderFromRootComposer:
                $removeJoinBuilderFromRootComposer,
          ),
    );
    return composer;
  }
}

class $$CareLogsTableTableManager
    extends
        RootTableManager<
          _$AppDatabase,
          $CareLogsTable,
          CareLog,
          $$CareLogsTableFilterComposer,
          $$CareLogsTableOrderingComposer,
          $$CareLogsTableAnnotationComposer,
          $$CareLogsTableCreateCompanionBuilder,
          $$CareLogsTableUpdateCompanionBuilder,
          (CareLog, $$CareLogsTableReferences),
          CareLog,
          PrefetchHooks Function({
            bool plantId,
            bool scheduleId,
            bool fertilizerId,
          })
        > {
  $$CareLogsTableTableManager(_$AppDatabase db, $CareLogsTable table)
    : super(
        TableManagerState(
          db: db,
          table: table,
          createFilteringComposer: () =>
              $$CareLogsTableFilterComposer($db: db, $table: table),
          createOrderingComposer: () =>
              $$CareLogsTableOrderingComposer($db: db, $table: table),
          createComputedFieldComposer: () =>
              $$CareLogsTableAnnotationComposer($db: db, $table: table),
          updateCompanionCallback:
              ({
                Value<int> id = const Value.absent(),
                Value<int> plantId = const Value.absent(),
                Value<int?> scheduleId = const Value.absent(),
                Value<CareTaskType> taskType = const Value.absent(),
                Value<CareLogAction> action = const Value.absent(),
                Value<DateTime> loggedAt = const Value.absent(),
                Value<int?> fertilizerId = const Value.absent(),
                Value<String?> dilutionUsed = const Value.absent(),
                Value<String?> notes = const Value.absent(),
              }) => CareLogsCompanion(
                id: id,
                plantId: plantId,
                scheduleId: scheduleId,
                taskType: taskType,
                action: action,
                loggedAt: loggedAt,
                fertilizerId: fertilizerId,
                dilutionUsed: dilutionUsed,
                notes: notes,
              ),
          createCompanionCallback:
              ({
                Value<int> id = const Value.absent(),
                required int plantId,
                Value<int?> scheduleId = const Value.absent(),
                required CareTaskType taskType,
                required CareLogAction action,
                Value<DateTime> loggedAt = const Value.absent(),
                Value<int?> fertilizerId = const Value.absent(),
                Value<String?> dilutionUsed = const Value.absent(),
                Value<String?> notes = const Value.absent(),
              }) => CareLogsCompanion.insert(
                id: id,
                plantId: plantId,
                scheduleId: scheduleId,
                taskType: taskType,
                action: action,
                loggedAt: loggedAt,
                fertilizerId: fertilizerId,
                dilutionUsed: dilutionUsed,
                notes: notes,
              ),
          withReferenceMapper: (p0) => p0
              .map(
                (e) => (
                  e.readTable<$CareLogsTable, CareLog>(table),
                  $$CareLogsTableReferences(db, table, e),
                ),
              )
              .toList(),
          prefetchHooksCallback:
              ({plantId = false, scheduleId = false, fertilizerId = false}) {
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
                        if (plantId) {
                          state = state.withJoin(
                            currentTable: table,
                            currentColumn: table.plantId,
                            referencedTable: $$CareLogsTableReferences
                                ._plantIdTable(db),
                            referencedColumn: $$CareLogsTableReferences
                                ._plantIdTable(db)
                                .id,
                          ) as T;
                        }
                        if (scheduleId) {
                          state = state.withJoin(
                            currentTable: table,
                            currentColumn: table.scheduleId,
                            referencedTable: $$CareLogsTableReferences
                                ._scheduleIdTable(db),
                            referencedColumn: $$CareLogsTableReferences
                                ._scheduleIdTable(db)
                                .id,
                          ) as T;
                        }
                        if (fertilizerId) {
                          state = state.withJoin(
                            currentTable: table,
                            currentColumn: table.fertilizerId,
                            referencedTable: $$CareLogsTableReferences
                                ._fertilizerIdTable(db),
                            referencedColumn: $$CareLogsTableReferences
                                ._fertilizerIdTable(db)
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

typedef $$CareLogsTableProcessedTableManager =
    ProcessedTableManager<
      _$AppDatabase,
      $CareLogsTable,
      CareLog,
      $$CareLogsTableFilterComposer,
      $$CareLogsTableOrderingComposer,
      $$CareLogsTableAnnotationComposer,
      $$CareLogsTableCreateCompanionBuilder,
      $$CareLogsTableUpdateCompanionBuilder,
      (CareLog, $$CareLogsTableReferences),
      CareLog,
      PrefetchHooks Function({bool plantId, bool scheduleId, bool fertilizerId})
    >;
typedef $$GrowthPhotosTableCreateCompanionBuilder =
    GrowthPhotosCompanion Function({
      Value<int> id,
      required int plantId,
      required String filePath,
      Value<DateTime> takenAt,
      Value<String?> note,
    });
typedef $$GrowthPhotosTableUpdateCompanionBuilder =
    GrowthPhotosCompanion Function({
      Value<int> id,
      Value<int> plantId,
      Value<String> filePath,
      Value<DateTime> takenAt,
      Value<String?> note,
    });

final class $$GrowthPhotosTableReferences
    extends BaseReferences<_$AppDatabase, $GrowthPhotosTable, GrowthPhoto> {
  $$GrowthPhotosTableReferences(super.$_db, super.$_table, super.$_typedResult);

  static $PlantsTable _plantIdTable(_$AppDatabase db) =>
      db.plants.createAlias('growth_photos__plant_id__plants__id');

  $$PlantsTableProcessedTableManager get plantId {
    final $_column = $_itemColumn<int>('plant_id')!;

    final manager = $$PlantsTableTableManager(
      $_db,
      $_db.plants,
    ).filter((f) => f.id.sqlEquals($_column));
    final item = $_typedResult.readTableOrNull(_plantIdTable($_db));
    if (item == null) return manager;
    return ProcessedTableManager(
      manager.$state.copyWith(prefetchedData: [item]),
    );
  }
}

class $$GrowthPhotosTableFilterComposer
    extends Composer<_$AppDatabase, $GrowthPhotosTable> {
  $$GrowthPhotosTableFilterComposer({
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

  ColumnFilters<String> get filePath => $composableBuilder(
    column: $table.filePath,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<DateTime> get takenAt => $composableBuilder(
    column: $table.takenAt,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get note => $composableBuilder(
    column: $table.note,
    builder: (column) => ColumnFilters(column),
  );

  $$PlantsTableFilterComposer get plantId {
    final $$PlantsTableFilterComposer composer = $composerBuilder(
      composer: this,
      getCurrentColumn: (t) => t.plantId,
      referencedTable: $db.plants,
      getReferencedColumn: (t) => t.id,
      builder:
          (
            joinBuilder, {
            $addJoinBuilderToRootComposer,
            $removeJoinBuilderFromRootComposer,
          }) => $$PlantsTableFilterComposer(
            $db: $db,
            $table: $db.plants,
            $addJoinBuilderToRootComposer: $addJoinBuilderToRootComposer,
            joinBuilder: joinBuilder,
            $removeJoinBuilderFromRootComposer:
                $removeJoinBuilderFromRootComposer,
          ),
    );
    return composer;
  }
}

class $$GrowthPhotosTableOrderingComposer
    extends Composer<_$AppDatabase, $GrowthPhotosTable> {
  $$GrowthPhotosTableOrderingComposer({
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

  ColumnOrderings<String> get filePath => $composableBuilder(
    column: $table.filePath,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<DateTime> get takenAt => $composableBuilder(
    column: $table.takenAt,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get note => $composableBuilder(
    column: $table.note,
    builder: (column) => ColumnOrderings(column),
  );

  $$PlantsTableOrderingComposer get plantId {
    final $$PlantsTableOrderingComposer composer = $composerBuilder(
      composer: this,
      getCurrentColumn: (t) => t.plantId,
      referencedTable: $db.plants,
      getReferencedColumn: (t) => t.id,
      builder:
          (
            joinBuilder, {
            $addJoinBuilderToRootComposer,
            $removeJoinBuilderFromRootComposer,
          }) => $$PlantsTableOrderingComposer(
            $db: $db,
            $table: $db.plants,
            $addJoinBuilderToRootComposer: $addJoinBuilderToRootComposer,
            joinBuilder: joinBuilder,
            $removeJoinBuilderFromRootComposer:
                $removeJoinBuilderFromRootComposer,
          ),
    );
    return composer;
  }
}

class $$GrowthPhotosTableAnnotationComposer
    extends Composer<_$AppDatabase, $GrowthPhotosTable> {
  $$GrowthPhotosTableAnnotationComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  GeneratedColumn<int> get id =>
      $composableBuilder(column: $table.id, builder: (column) => column);

  GeneratedColumn<String> get filePath =>
      $composableBuilder(column: $table.filePath, builder: (column) => column);

  GeneratedColumn<DateTime> get takenAt =>
      $composableBuilder(column: $table.takenAt, builder: (column) => column);

  GeneratedColumn<String> get note =>
      $composableBuilder(column: $table.note, builder: (column) => column);

  $$PlantsTableAnnotationComposer get plantId {
    final $$PlantsTableAnnotationComposer composer = $composerBuilder(
      composer: this,
      getCurrentColumn: (t) => t.plantId,
      referencedTable: $db.plants,
      getReferencedColumn: (t) => t.id,
      builder:
          (
            joinBuilder, {
            $addJoinBuilderToRootComposer,
            $removeJoinBuilderFromRootComposer,
          }) => $$PlantsTableAnnotationComposer(
            $db: $db,
            $table: $db.plants,
            $addJoinBuilderToRootComposer: $addJoinBuilderToRootComposer,
            joinBuilder: joinBuilder,
            $removeJoinBuilderFromRootComposer:
                $removeJoinBuilderFromRootComposer,
          ),
    );
    return composer;
  }
}

class $$GrowthPhotosTableTableManager
    extends
        RootTableManager<
          _$AppDatabase,
          $GrowthPhotosTable,
          GrowthPhoto,
          $$GrowthPhotosTableFilterComposer,
          $$GrowthPhotosTableOrderingComposer,
          $$GrowthPhotosTableAnnotationComposer,
          $$GrowthPhotosTableCreateCompanionBuilder,
          $$GrowthPhotosTableUpdateCompanionBuilder,
          (GrowthPhoto, $$GrowthPhotosTableReferences),
          GrowthPhoto,
          PrefetchHooks Function({bool plantId})
        > {
  $$GrowthPhotosTableTableManager(_$AppDatabase db, $GrowthPhotosTable table)
    : super(
        TableManagerState(
          db: db,
          table: table,
          createFilteringComposer: () =>
              $$GrowthPhotosTableFilterComposer($db: db, $table: table),
          createOrderingComposer: () =>
              $$GrowthPhotosTableOrderingComposer($db: db, $table: table),
          createComputedFieldComposer: () =>
              $$GrowthPhotosTableAnnotationComposer($db: db, $table: table),
          updateCompanionCallback:
              ({
                Value<int> id = const Value.absent(),
                Value<int> plantId = const Value.absent(),
                Value<String> filePath = const Value.absent(),
                Value<DateTime> takenAt = const Value.absent(),
                Value<String?> note = const Value.absent(),
              }) => GrowthPhotosCompanion(
                id: id,
                plantId: plantId,
                filePath: filePath,
                takenAt: takenAt,
                note: note,
              ),
          createCompanionCallback:
              ({
                Value<int> id = const Value.absent(),
                required int plantId,
                required String filePath,
                Value<DateTime> takenAt = const Value.absent(),
                Value<String?> note = const Value.absent(),
              }) => GrowthPhotosCompanion.insert(
                id: id,
                plantId: plantId,
                filePath: filePath,
                takenAt: takenAt,
                note: note,
              ),
          withReferenceMapper: (p0) => p0
              .map(
                (e) => (
                  e.readTable<$GrowthPhotosTable, GrowthPhoto>(table),
                  $$GrowthPhotosTableReferences(db, table, e),
                ),
              )
              .toList(),
          prefetchHooksCallback: ({plantId = false}) {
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
                    if (plantId) {
                      state = state.withJoin(
                        currentTable: table,
                        currentColumn: table.plantId,
                        referencedTable: $$GrowthPhotosTableReferences
                            ._plantIdTable(db),
                        referencedColumn: $$GrowthPhotosTableReferences
                            ._plantIdTable(db)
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

typedef $$GrowthPhotosTableProcessedTableManager =
    ProcessedTableManager<
      _$AppDatabase,
      $GrowthPhotosTable,
      GrowthPhoto,
      $$GrowthPhotosTableFilterComposer,
      $$GrowthPhotosTableOrderingComposer,
      $$GrowthPhotosTableAnnotationComposer,
      $$GrowthPhotosTableCreateCompanionBuilder,
      $$GrowthPhotosTableUpdateCompanionBuilder,
      (GrowthPhoto, $$GrowthPhotosTableReferences),
      GrowthPhoto,
      PrefetchHooks Function({bool plantId})
    >;
typedef $$PropagationsTableCreateCompanionBuilder =
    PropagationsCompanion Function({
      Value<int> id,
      Value<int?> parentPlantId,
      required String name,
      Value<String?> speciesName,
      required PropagationMedium medium,
      Value<String?> containerNote,
      Value<PropagationStage> stage,
      Value<DateTime> startedAt,
      Value<int?> waterRefreshIntervalDays,
      Value<DateTime?> nextWaterRefreshAt,
      Value<String?> photoPath,
      Value<String?> notes,
    });
typedef $$PropagationsTableUpdateCompanionBuilder =
    PropagationsCompanion Function({
      Value<int> id,
      Value<int?> parentPlantId,
      Value<String> name,
      Value<String?> speciesName,
      Value<PropagationMedium> medium,
      Value<String?> containerNote,
      Value<PropagationStage> stage,
      Value<DateTime> startedAt,
      Value<int?> waterRefreshIntervalDays,
      Value<DateTime?> nextWaterRefreshAt,
      Value<String?> photoPath,
      Value<String?> notes,
    });

final class $$PropagationsTableReferences
    extends BaseReferences<_$AppDatabase, $PropagationsTable, Propagation> {
  $$PropagationsTableReferences(super.$_db, super.$_table, super.$_typedResult);

  static $PlantsTable _parentPlantIdTable(_$AppDatabase db) =>
      db.plants.createAlias('propagations__parent_plant_id__plants__id');

  $$PlantsTableProcessedTableManager? get parentPlantId {
    final $_column = $_itemColumn<int>('parent_plant_id');
    if ($_column == null) return null;
    final manager = $$PlantsTableTableManager(
      $_db,
      $_db.plants,
    ).filter((f) => f.id.sqlEquals($_column));
    final item = $_typedResult.readTableOrNull(_parentPlantIdTable($_db));
    if (item == null) return manager;
    return ProcessedTableManager(
      manager.$state.copyWith(prefetchedData: [item]),
    );
  }
}

class $$PropagationsTableFilterComposer
    extends Composer<_$AppDatabase, $PropagationsTable> {
  $$PropagationsTableFilterComposer({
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

  ColumnFilters<String> get speciesName => $composableBuilder(
    column: $table.speciesName,
    builder: (column) => ColumnFilters(column),
  );

  ColumnWithTypeConverterFilters<PropagationMedium, PropagationMedium, String>
  get medium => $composableBuilder(
    column: $table.medium,
    builder: (column) => ColumnWithTypeConverterFilters(column),
  );

  ColumnFilters<String> get containerNote => $composableBuilder(
    column: $table.containerNote,
    builder: (column) => ColumnFilters(column),
  );

  ColumnWithTypeConverterFilters<PropagationStage, PropagationStage, String>
  get stage => $composableBuilder(
    column: $table.stage,
    builder: (column) => ColumnWithTypeConverterFilters(column),
  );

  ColumnFilters<DateTime> get startedAt => $composableBuilder(
    column: $table.startedAt,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<int> get waterRefreshIntervalDays => $composableBuilder(
    column: $table.waterRefreshIntervalDays,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<DateTime> get nextWaterRefreshAt => $composableBuilder(
    column: $table.nextWaterRefreshAt,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get photoPath => $composableBuilder(
    column: $table.photoPath,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get notes => $composableBuilder(
    column: $table.notes,
    builder: (column) => ColumnFilters(column),
  );

  $$PlantsTableFilterComposer get parentPlantId {
    final $$PlantsTableFilterComposer composer = $composerBuilder(
      composer: this,
      getCurrentColumn: (t) => t.parentPlantId,
      referencedTable: $db.plants,
      getReferencedColumn: (t) => t.id,
      builder:
          (
            joinBuilder, {
            $addJoinBuilderToRootComposer,
            $removeJoinBuilderFromRootComposer,
          }) => $$PlantsTableFilterComposer(
            $db: $db,
            $table: $db.plants,
            $addJoinBuilderToRootComposer: $addJoinBuilderToRootComposer,
            joinBuilder: joinBuilder,
            $removeJoinBuilderFromRootComposer:
                $removeJoinBuilderFromRootComposer,
          ),
    );
    return composer;
  }
}

class $$PropagationsTableOrderingComposer
    extends Composer<_$AppDatabase, $PropagationsTable> {
  $$PropagationsTableOrderingComposer({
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

  ColumnOrderings<String> get speciesName => $composableBuilder(
    column: $table.speciesName,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get medium => $composableBuilder(
    column: $table.medium,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get containerNote => $composableBuilder(
    column: $table.containerNote,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get stage => $composableBuilder(
    column: $table.stage,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<DateTime> get startedAt => $composableBuilder(
    column: $table.startedAt,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<int> get waterRefreshIntervalDays => $composableBuilder(
    column: $table.waterRefreshIntervalDays,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<DateTime> get nextWaterRefreshAt => $composableBuilder(
    column: $table.nextWaterRefreshAt,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get photoPath => $composableBuilder(
    column: $table.photoPath,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get notes => $composableBuilder(
    column: $table.notes,
    builder: (column) => ColumnOrderings(column),
  );

  $$PlantsTableOrderingComposer get parentPlantId {
    final $$PlantsTableOrderingComposer composer = $composerBuilder(
      composer: this,
      getCurrentColumn: (t) => t.parentPlantId,
      referencedTable: $db.plants,
      getReferencedColumn: (t) => t.id,
      builder:
          (
            joinBuilder, {
            $addJoinBuilderToRootComposer,
            $removeJoinBuilderFromRootComposer,
          }) => $$PlantsTableOrderingComposer(
            $db: $db,
            $table: $db.plants,
            $addJoinBuilderToRootComposer: $addJoinBuilderToRootComposer,
            joinBuilder: joinBuilder,
            $removeJoinBuilderFromRootComposer:
                $removeJoinBuilderFromRootComposer,
          ),
    );
    return composer;
  }
}

class $$PropagationsTableAnnotationComposer
    extends Composer<_$AppDatabase, $PropagationsTable> {
  $$PropagationsTableAnnotationComposer({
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

  GeneratedColumn<String> get speciesName => $composableBuilder(
    column: $table.speciesName,
    builder: (column) => column,
  );

  GeneratedColumnWithTypeConverter<PropagationMedium, String> get medium =>
      $composableBuilder(column: $table.medium, builder: (column) => column);

  GeneratedColumn<String> get containerNote => $composableBuilder(
    column: $table.containerNote,
    builder: (column) => column,
  );

  GeneratedColumnWithTypeConverter<PropagationStage, String> get stage =>
      $composableBuilder(column: $table.stage, builder: (column) => column);

  GeneratedColumn<DateTime> get startedAt =>
      $composableBuilder(column: $table.startedAt, builder: (column) => column);

  GeneratedColumn<int> get waterRefreshIntervalDays => $composableBuilder(
    column: $table.waterRefreshIntervalDays,
    builder: (column) => column,
  );

  GeneratedColumn<DateTime> get nextWaterRefreshAt => $composableBuilder(
    column: $table.nextWaterRefreshAt,
    builder: (column) => column,
  );

  GeneratedColumn<String> get photoPath =>
      $composableBuilder(column: $table.photoPath, builder: (column) => column);

  GeneratedColumn<String> get notes =>
      $composableBuilder(column: $table.notes, builder: (column) => column);

  $$PlantsTableAnnotationComposer get parentPlantId {
    final $$PlantsTableAnnotationComposer composer = $composerBuilder(
      composer: this,
      getCurrentColumn: (t) => t.parentPlantId,
      referencedTable: $db.plants,
      getReferencedColumn: (t) => t.id,
      builder:
          (
            joinBuilder, {
            $addJoinBuilderToRootComposer,
            $removeJoinBuilderFromRootComposer,
          }) => $$PlantsTableAnnotationComposer(
            $db: $db,
            $table: $db.plants,
            $addJoinBuilderToRootComposer: $addJoinBuilderToRootComposer,
            joinBuilder: joinBuilder,
            $removeJoinBuilderFromRootComposer:
                $removeJoinBuilderFromRootComposer,
          ),
    );
    return composer;
  }
}

class $$PropagationsTableTableManager
    extends
        RootTableManager<
          _$AppDatabase,
          $PropagationsTable,
          Propagation,
          $$PropagationsTableFilterComposer,
          $$PropagationsTableOrderingComposer,
          $$PropagationsTableAnnotationComposer,
          $$PropagationsTableCreateCompanionBuilder,
          $$PropagationsTableUpdateCompanionBuilder,
          (Propagation, $$PropagationsTableReferences),
          Propagation,
          PrefetchHooks Function({bool parentPlantId})
        > {
  $$PropagationsTableTableManager(_$AppDatabase db, $PropagationsTable table)
    : super(
        TableManagerState(
          db: db,
          table: table,
          createFilteringComposer: () =>
              $$PropagationsTableFilterComposer($db: db, $table: table),
          createOrderingComposer: () =>
              $$PropagationsTableOrderingComposer($db: db, $table: table),
          createComputedFieldComposer: () =>
              $$PropagationsTableAnnotationComposer($db: db, $table: table),
          updateCompanionCallback:
              ({
                Value<int> id = const Value.absent(),
                Value<int?> parentPlantId = const Value.absent(),
                Value<String> name = const Value.absent(),
                Value<String?> speciesName = const Value.absent(),
                Value<PropagationMedium> medium = const Value.absent(),
                Value<String?> containerNote = const Value.absent(),
                Value<PropagationStage> stage = const Value.absent(),
                Value<DateTime> startedAt = const Value.absent(),
                Value<int?> waterRefreshIntervalDays = const Value.absent(),
                Value<DateTime?> nextWaterRefreshAt = const Value.absent(),
                Value<String?> photoPath = const Value.absent(),
                Value<String?> notes = const Value.absent(),
              }) => PropagationsCompanion(
                id: id,
                parentPlantId: parentPlantId,
                name: name,
                speciesName: speciesName,
                medium: medium,
                containerNote: containerNote,
                stage: stage,
                startedAt: startedAt,
                waterRefreshIntervalDays: waterRefreshIntervalDays,
                nextWaterRefreshAt: nextWaterRefreshAt,
                photoPath: photoPath,
                notes: notes,
              ),
          createCompanionCallback:
              ({
                Value<int> id = const Value.absent(),
                Value<int?> parentPlantId = const Value.absent(),
                required String name,
                Value<String?> speciesName = const Value.absent(),
                required PropagationMedium medium,
                Value<String?> containerNote = const Value.absent(),
                Value<PropagationStage> stage = const Value.absent(),
                Value<DateTime> startedAt = const Value.absent(),
                Value<int?> waterRefreshIntervalDays = const Value.absent(),
                Value<DateTime?> nextWaterRefreshAt = const Value.absent(),
                Value<String?> photoPath = const Value.absent(),
                Value<String?> notes = const Value.absent(),
              }) => PropagationsCompanion.insert(
                id: id,
                parentPlantId: parentPlantId,
                name: name,
                speciesName: speciesName,
                medium: medium,
                containerNote: containerNote,
                stage: stage,
                startedAt: startedAt,
                waterRefreshIntervalDays: waterRefreshIntervalDays,
                nextWaterRefreshAt: nextWaterRefreshAt,
                photoPath: photoPath,
                notes: notes,
              ),
          withReferenceMapper: (p0) => p0
              .map(
                (e) => (
                  e.readTable<$PropagationsTable, Propagation>(table),
                  $$PropagationsTableReferences(db, table, e),
                ),
              )
              .toList(),
          prefetchHooksCallback: ({parentPlantId = false}) {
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
                    if (parentPlantId) {
                      state = state.withJoin(
                        currentTable: table,
                        currentColumn: table.parentPlantId,
                        referencedTable: $$PropagationsTableReferences
                            ._parentPlantIdTable(db),
                        referencedColumn: $$PropagationsTableReferences
                            ._parentPlantIdTable(db)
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

typedef $$PropagationsTableProcessedTableManager =
    ProcessedTableManager<
      _$AppDatabase,
      $PropagationsTable,
      Propagation,
      $$PropagationsTableFilterComposer,
      $$PropagationsTableOrderingComposer,
      $$PropagationsTableAnnotationComposer,
      $$PropagationsTableCreateCompanionBuilder,
      $$PropagationsTableUpdateCompanionBuilder,
      (Propagation, $$PropagationsTableReferences),
      Propagation,
      PrefetchHooks Function({bool parentPlantId})
    >;
typedef $$WishlistItemsTableCreateCompanionBuilder =
    WishlistItemsCompanion Function({
      Value<int> id,
      Value<String?> speciesKey,
      required String commonName,
      required String speciesName,
      Value<int?> targetSpaceId,
      Value<String?> notes,
      Value<String?> photoPath,
      Value<int> priority,
      Value<DateTime> createdAt,
    });
typedef $$WishlistItemsTableUpdateCompanionBuilder =
    WishlistItemsCompanion Function({
      Value<int> id,
      Value<String?> speciesKey,
      Value<String> commonName,
      Value<String> speciesName,
      Value<int?> targetSpaceId,
      Value<String?> notes,
      Value<String?> photoPath,
      Value<int> priority,
      Value<DateTime> createdAt,
    });

final class $$WishlistItemsTableReferences
    extends BaseReferences<_$AppDatabase, $WishlistItemsTable, WishlistItem> {
  $$WishlistItemsTableReferences(
    super.$_db,
    super.$_table,
    super.$_typedResult,
  );

  static $SpacesTable _targetSpaceIdTable(_$AppDatabase db) =>
      db.spaces.createAlias('wishlist_items__target_space_id__spaces__id');

  $$SpacesTableProcessedTableManager? get targetSpaceId {
    final $_column = $_itemColumn<int>('target_space_id');
    if ($_column == null) return null;
    final manager = $$SpacesTableTableManager(
      $_db,
      $_db.spaces,
    ).filter((f) => f.id.sqlEquals($_column));
    final item = $_typedResult.readTableOrNull(_targetSpaceIdTable($_db));
    if (item == null) return manager;
    return ProcessedTableManager(
      manager.$state.copyWith(prefetchedData: [item]),
    );
  }
}

class $$WishlistItemsTableFilterComposer
    extends Composer<_$AppDatabase, $WishlistItemsTable> {
  $$WishlistItemsTableFilterComposer({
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

  ColumnFilters<String> get speciesKey => $composableBuilder(
    column: $table.speciesKey,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get commonName => $composableBuilder(
    column: $table.commonName,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get speciesName => $composableBuilder(
    column: $table.speciesName,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get notes => $composableBuilder(
    column: $table.notes,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get photoPath => $composableBuilder(
    column: $table.photoPath,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<int> get priority => $composableBuilder(
    column: $table.priority,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<DateTime> get createdAt => $composableBuilder(
    column: $table.createdAt,
    builder: (column) => ColumnFilters(column),
  );

  $$SpacesTableFilterComposer get targetSpaceId {
    final $$SpacesTableFilterComposer composer = $composerBuilder(
      composer: this,
      getCurrentColumn: (t) => t.targetSpaceId,
      referencedTable: $db.spaces,
      getReferencedColumn: (t) => t.id,
      builder:
          (
            joinBuilder, {
            $addJoinBuilderToRootComposer,
            $removeJoinBuilderFromRootComposer,
          }) => $$SpacesTableFilterComposer(
            $db: $db,
            $table: $db.spaces,
            $addJoinBuilderToRootComposer: $addJoinBuilderToRootComposer,
            joinBuilder: joinBuilder,
            $removeJoinBuilderFromRootComposer:
                $removeJoinBuilderFromRootComposer,
          ),
    );
    return composer;
  }
}

class $$WishlistItemsTableOrderingComposer
    extends Composer<_$AppDatabase, $WishlistItemsTable> {
  $$WishlistItemsTableOrderingComposer({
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

  ColumnOrderings<String> get speciesKey => $composableBuilder(
    column: $table.speciesKey,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get commonName => $composableBuilder(
    column: $table.commonName,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get speciesName => $composableBuilder(
    column: $table.speciesName,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get notes => $composableBuilder(
    column: $table.notes,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get photoPath => $composableBuilder(
    column: $table.photoPath,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<int> get priority => $composableBuilder(
    column: $table.priority,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<DateTime> get createdAt => $composableBuilder(
    column: $table.createdAt,
    builder: (column) => ColumnOrderings(column),
  );

  $$SpacesTableOrderingComposer get targetSpaceId {
    final $$SpacesTableOrderingComposer composer = $composerBuilder(
      composer: this,
      getCurrentColumn: (t) => t.targetSpaceId,
      referencedTable: $db.spaces,
      getReferencedColumn: (t) => t.id,
      builder:
          (
            joinBuilder, {
            $addJoinBuilderToRootComposer,
            $removeJoinBuilderFromRootComposer,
          }) => $$SpacesTableOrderingComposer(
            $db: $db,
            $table: $db.spaces,
            $addJoinBuilderToRootComposer: $addJoinBuilderToRootComposer,
            joinBuilder: joinBuilder,
            $removeJoinBuilderFromRootComposer:
                $removeJoinBuilderFromRootComposer,
          ),
    );
    return composer;
  }
}

class $$WishlistItemsTableAnnotationComposer
    extends Composer<_$AppDatabase, $WishlistItemsTable> {
  $$WishlistItemsTableAnnotationComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  GeneratedColumn<int> get id =>
      $composableBuilder(column: $table.id, builder: (column) => column);

  GeneratedColumn<String> get speciesKey => $composableBuilder(
    column: $table.speciesKey,
    builder: (column) => column,
  );

  GeneratedColumn<String> get commonName => $composableBuilder(
    column: $table.commonName,
    builder: (column) => column,
  );

  GeneratedColumn<String> get speciesName => $composableBuilder(
    column: $table.speciesName,
    builder: (column) => column,
  );

  GeneratedColumn<String> get notes =>
      $composableBuilder(column: $table.notes, builder: (column) => column);

  GeneratedColumn<String> get photoPath =>
      $composableBuilder(column: $table.photoPath, builder: (column) => column);

  GeneratedColumn<int> get priority =>
      $composableBuilder(column: $table.priority, builder: (column) => column);

  GeneratedColumn<DateTime> get createdAt =>
      $composableBuilder(column: $table.createdAt, builder: (column) => column);

  $$SpacesTableAnnotationComposer get targetSpaceId {
    final $$SpacesTableAnnotationComposer composer = $composerBuilder(
      composer: this,
      getCurrentColumn: (t) => t.targetSpaceId,
      referencedTable: $db.spaces,
      getReferencedColumn: (t) => t.id,
      builder:
          (
            joinBuilder, {
            $addJoinBuilderToRootComposer,
            $removeJoinBuilderFromRootComposer,
          }) => $$SpacesTableAnnotationComposer(
            $db: $db,
            $table: $db.spaces,
            $addJoinBuilderToRootComposer: $addJoinBuilderToRootComposer,
            joinBuilder: joinBuilder,
            $removeJoinBuilderFromRootComposer:
                $removeJoinBuilderFromRootComposer,
          ),
    );
    return composer;
  }
}

class $$WishlistItemsTableTableManager
    extends
        RootTableManager<
          _$AppDatabase,
          $WishlistItemsTable,
          WishlistItem,
          $$WishlistItemsTableFilterComposer,
          $$WishlistItemsTableOrderingComposer,
          $$WishlistItemsTableAnnotationComposer,
          $$WishlistItemsTableCreateCompanionBuilder,
          $$WishlistItemsTableUpdateCompanionBuilder,
          (WishlistItem, $$WishlistItemsTableReferences),
          WishlistItem,
          PrefetchHooks Function({bool targetSpaceId})
        > {
  $$WishlistItemsTableTableManager(_$AppDatabase db, $WishlistItemsTable table)
    : super(
        TableManagerState(
          db: db,
          table: table,
          createFilteringComposer: () =>
              $$WishlistItemsTableFilterComposer($db: db, $table: table),
          createOrderingComposer: () =>
              $$WishlistItemsTableOrderingComposer($db: db, $table: table),
          createComputedFieldComposer: () =>
              $$WishlistItemsTableAnnotationComposer($db: db, $table: table),
          updateCompanionCallback:
              ({
                Value<int> id = const Value.absent(),
                Value<String?> speciesKey = const Value.absent(),
                Value<String> commonName = const Value.absent(),
                Value<String> speciesName = const Value.absent(),
                Value<int?> targetSpaceId = const Value.absent(),
                Value<String?> notes = const Value.absent(),
                Value<String?> photoPath = const Value.absent(),
                Value<int> priority = const Value.absent(),
                Value<DateTime> createdAt = const Value.absent(),
              }) => WishlistItemsCompanion(
                id: id,
                speciesKey: speciesKey,
                commonName: commonName,
                speciesName: speciesName,
                targetSpaceId: targetSpaceId,
                notes: notes,
                photoPath: photoPath,
                priority: priority,
                createdAt: createdAt,
              ),
          createCompanionCallback:
              ({
                Value<int> id = const Value.absent(),
                Value<String?> speciesKey = const Value.absent(),
                required String commonName,
                required String speciesName,
                Value<int?> targetSpaceId = const Value.absent(),
                Value<String?> notes = const Value.absent(),
                Value<String?> photoPath = const Value.absent(),
                Value<int> priority = const Value.absent(),
                Value<DateTime> createdAt = const Value.absent(),
              }) => WishlistItemsCompanion.insert(
                id: id,
                speciesKey: speciesKey,
                commonName: commonName,
                speciesName: speciesName,
                targetSpaceId: targetSpaceId,
                notes: notes,
                photoPath: photoPath,
                priority: priority,
                createdAt: createdAt,
              ),
          withReferenceMapper: (p0) => p0
              .map(
                (e) => (
                  e.readTable<$WishlistItemsTable, WishlistItem>(table),
                  $$WishlistItemsTableReferences(db, table, e),
                ),
              )
              .toList(),
          prefetchHooksCallback: ({targetSpaceId = false}) {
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
                    if (targetSpaceId) {
                      state = state.withJoin(
                        currentTable: table,
                        currentColumn: table.targetSpaceId,
                        referencedTable: $$WishlistItemsTableReferences
                            ._targetSpaceIdTable(db),
                        referencedColumn: $$WishlistItemsTableReferences
                            ._targetSpaceIdTable(db)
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

typedef $$WishlistItemsTableProcessedTableManager =
    ProcessedTableManager<
      _$AppDatabase,
      $WishlistItemsTable,
      WishlistItem,
      $$WishlistItemsTableFilterComposer,
      $$WishlistItemsTableOrderingComposer,
      $$WishlistItemsTableAnnotationComposer,
      $$WishlistItemsTableCreateCompanionBuilder,
      $$WishlistItemsTableUpdateCompanionBuilder,
      (WishlistItem, $$WishlistItemsTableReferences),
      WishlistItem,
      PrefetchHooks Function({bool targetSpaceId})
    >;
typedef $$HealthDiagnosesTableCreateCompanionBuilder =
    HealthDiagnosesCompanion Function({
      Value<int> id,
      required int plantId,
      Value<String?> photoPath,
      Value<String> symptomSummary,
      required String diagnosisTitle,
      Value<String> causeCategory,
      Value<String> severity,
      Value<String> treatmentPlan,
      Value<HealthDiagnosisStatus> status,
      Value<DateTime> diagnosedAt,
      Value<DateTime?> resolvedAt,
    });
typedef $$HealthDiagnosesTableUpdateCompanionBuilder =
    HealthDiagnosesCompanion Function({
      Value<int> id,
      Value<int> plantId,
      Value<String?> photoPath,
      Value<String> symptomSummary,
      Value<String> diagnosisTitle,
      Value<String> causeCategory,
      Value<String> severity,
      Value<String> treatmentPlan,
      Value<HealthDiagnosisStatus> status,
      Value<DateTime> diagnosedAt,
      Value<DateTime?> resolvedAt,
    });

final class $$HealthDiagnosesTableReferences
    extends
        BaseReferences<_$AppDatabase, $HealthDiagnosesTable, HealthDiagnose> {
  $$HealthDiagnosesTableReferences(
    super.$_db,
    super.$_table,
    super.$_typedResult,
  );

  static $PlantsTable _plantIdTable(_$AppDatabase db) =>
      db.plants.createAlias('health_diagnoses__plant_id__plants__id');

  $$PlantsTableProcessedTableManager get plantId {
    final $_column = $_itemColumn<int>('plant_id')!;

    final manager = $$PlantsTableTableManager(
      $_db,
      $_db.plants,
    ).filter((f) => f.id.sqlEquals($_column));
    final item = $_typedResult.readTableOrNull(_plantIdTable($_db));
    if (item == null) return manager;
    return ProcessedTableManager(
      manager.$state.copyWith(prefetchedData: [item]),
    );
  }
}

class $$HealthDiagnosesTableFilterComposer
    extends Composer<_$AppDatabase, $HealthDiagnosesTable> {
  $$HealthDiagnosesTableFilterComposer({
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

  ColumnFilters<String> get photoPath => $composableBuilder(
    column: $table.photoPath,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get symptomSummary => $composableBuilder(
    column: $table.symptomSummary,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get diagnosisTitle => $composableBuilder(
    column: $table.diagnosisTitle,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get causeCategory => $composableBuilder(
    column: $table.causeCategory,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get severity => $composableBuilder(
    column: $table.severity,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get treatmentPlan => $composableBuilder(
    column: $table.treatmentPlan,
    builder: (column) => ColumnFilters(column),
  );

  ColumnWithTypeConverterFilters<
    HealthDiagnosisStatus,
    HealthDiagnosisStatus,
    String
  >
  get status => $composableBuilder(
    column: $table.status,
    builder: (column) => ColumnWithTypeConverterFilters(column),
  );

  ColumnFilters<DateTime> get diagnosedAt => $composableBuilder(
    column: $table.diagnosedAt,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<DateTime> get resolvedAt => $composableBuilder(
    column: $table.resolvedAt,
    builder: (column) => ColumnFilters(column),
  );

  $$PlantsTableFilterComposer get plantId {
    final $$PlantsTableFilterComposer composer = $composerBuilder(
      composer: this,
      getCurrentColumn: (t) => t.plantId,
      referencedTable: $db.plants,
      getReferencedColumn: (t) => t.id,
      builder:
          (
            joinBuilder, {
            $addJoinBuilderToRootComposer,
            $removeJoinBuilderFromRootComposer,
          }) => $$PlantsTableFilterComposer(
            $db: $db,
            $table: $db.plants,
            $addJoinBuilderToRootComposer: $addJoinBuilderToRootComposer,
            joinBuilder: joinBuilder,
            $removeJoinBuilderFromRootComposer:
                $removeJoinBuilderFromRootComposer,
          ),
    );
    return composer;
  }
}

class $$HealthDiagnosesTableOrderingComposer
    extends Composer<_$AppDatabase, $HealthDiagnosesTable> {
  $$HealthDiagnosesTableOrderingComposer({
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

  ColumnOrderings<String> get photoPath => $composableBuilder(
    column: $table.photoPath,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get symptomSummary => $composableBuilder(
    column: $table.symptomSummary,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get diagnosisTitle => $composableBuilder(
    column: $table.diagnosisTitle,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get causeCategory => $composableBuilder(
    column: $table.causeCategory,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get severity => $composableBuilder(
    column: $table.severity,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get treatmentPlan => $composableBuilder(
    column: $table.treatmentPlan,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get status => $composableBuilder(
    column: $table.status,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<DateTime> get diagnosedAt => $composableBuilder(
    column: $table.diagnosedAt,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<DateTime> get resolvedAt => $composableBuilder(
    column: $table.resolvedAt,
    builder: (column) => ColumnOrderings(column),
  );

  $$PlantsTableOrderingComposer get plantId {
    final $$PlantsTableOrderingComposer composer = $composerBuilder(
      composer: this,
      getCurrentColumn: (t) => t.plantId,
      referencedTable: $db.plants,
      getReferencedColumn: (t) => t.id,
      builder:
          (
            joinBuilder, {
            $addJoinBuilderToRootComposer,
            $removeJoinBuilderFromRootComposer,
          }) => $$PlantsTableOrderingComposer(
            $db: $db,
            $table: $db.plants,
            $addJoinBuilderToRootComposer: $addJoinBuilderToRootComposer,
            joinBuilder: joinBuilder,
            $removeJoinBuilderFromRootComposer:
                $removeJoinBuilderFromRootComposer,
          ),
    );
    return composer;
  }
}

class $$HealthDiagnosesTableAnnotationComposer
    extends Composer<_$AppDatabase, $HealthDiagnosesTable> {
  $$HealthDiagnosesTableAnnotationComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  GeneratedColumn<int> get id =>
      $composableBuilder(column: $table.id, builder: (column) => column);

  GeneratedColumn<String> get photoPath =>
      $composableBuilder(column: $table.photoPath, builder: (column) => column);

  GeneratedColumn<String> get symptomSummary => $composableBuilder(
    column: $table.symptomSummary,
    builder: (column) => column,
  );

  GeneratedColumn<String> get diagnosisTitle => $composableBuilder(
    column: $table.diagnosisTitle,
    builder: (column) => column,
  );

  GeneratedColumn<String> get causeCategory => $composableBuilder(
    column: $table.causeCategory,
    builder: (column) => column,
  );

  GeneratedColumn<String> get severity =>
      $composableBuilder(column: $table.severity, builder: (column) => column);

  GeneratedColumn<String> get treatmentPlan => $composableBuilder(
    column: $table.treatmentPlan,
    builder: (column) => column,
  );

  GeneratedColumnWithTypeConverter<HealthDiagnosisStatus, String> get status =>
      $composableBuilder(column: $table.status, builder: (column) => column);

  GeneratedColumn<DateTime> get diagnosedAt => $composableBuilder(
    column: $table.diagnosedAt,
    builder: (column) => column,
  );

  GeneratedColumn<DateTime> get resolvedAt => $composableBuilder(
    column: $table.resolvedAt,
    builder: (column) => column,
  );

  $$PlantsTableAnnotationComposer get plantId {
    final $$PlantsTableAnnotationComposer composer = $composerBuilder(
      composer: this,
      getCurrentColumn: (t) => t.plantId,
      referencedTable: $db.plants,
      getReferencedColumn: (t) => t.id,
      builder:
          (
            joinBuilder, {
            $addJoinBuilderToRootComposer,
            $removeJoinBuilderFromRootComposer,
          }) => $$PlantsTableAnnotationComposer(
            $db: $db,
            $table: $db.plants,
            $addJoinBuilderToRootComposer: $addJoinBuilderToRootComposer,
            joinBuilder: joinBuilder,
            $removeJoinBuilderFromRootComposer:
                $removeJoinBuilderFromRootComposer,
          ),
    );
    return composer;
  }
}

class $$HealthDiagnosesTableTableManager
    extends
        RootTableManager<
          _$AppDatabase,
          $HealthDiagnosesTable,
          HealthDiagnose,
          $$HealthDiagnosesTableFilterComposer,
          $$HealthDiagnosesTableOrderingComposer,
          $$HealthDiagnosesTableAnnotationComposer,
          $$HealthDiagnosesTableCreateCompanionBuilder,
          $$HealthDiagnosesTableUpdateCompanionBuilder,
          (HealthDiagnose, $$HealthDiagnosesTableReferences),
          HealthDiagnose,
          PrefetchHooks Function({bool plantId})
        > {
  $$HealthDiagnosesTableTableManager(
    _$AppDatabase db,
    $HealthDiagnosesTable table,
  ) : super(
        TableManagerState(
          db: db,
          table: table,
          createFilteringComposer: () =>
              $$HealthDiagnosesTableFilterComposer($db: db, $table: table),
          createOrderingComposer: () =>
              $$HealthDiagnosesTableOrderingComposer($db: db, $table: table),
          createComputedFieldComposer: () =>
              $$HealthDiagnosesTableAnnotationComposer($db: db, $table: table),
          updateCompanionCallback:
              ({
                Value<int> id = const Value.absent(),
                Value<int> plantId = const Value.absent(),
                Value<String?> photoPath = const Value.absent(),
                Value<String> symptomSummary = const Value.absent(),
                Value<String> diagnosisTitle = const Value.absent(),
                Value<String> causeCategory = const Value.absent(),
                Value<String> severity = const Value.absent(),
                Value<String> treatmentPlan = const Value.absent(),
                Value<HealthDiagnosisStatus> status = const Value.absent(),
                Value<DateTime> diagnosedAt = const Value.absent(),
                Value<DateTime?> resolvedAt = const Value.absent(),
              }) => HealthDiagnosesCompanion(
                id: id,
                plantId: plantId,
                photoPath: photoPath,
                symptomSummary: symptomSummary,
                diagnosisTitle: diagnosisTitle,
                causeCategory: causeCategory,
                severity: severity,
                treatmentPlan: treatmentPlan,
                status: status,
                diagnosedAt: diagnosedAt,
                resolvedAt: resolvedAt,
              ),
          createCompanionCallback:
              ({
                Value<int> id = const Value.absent(),
                required int plantId,
                Value<String?> photoPath = const Value.absent(),
                Value<String> symptomSummary = const Value.absent(),
                required String diagnosisTitle,
                Value<String> causeCategory = const Value.absent(),
                Value<String> severity = const Value.absent(),
                Value<String> treatmentPlan = const Value.absent(),
                Value<HealthDiagnosisStatus> status = const Value.absent(),
                Value<DateTime> diagnosedAt = const Value.absent(),
                Value<DateTime?> resolvedAt = const Value.absent(),
              }) => HealthDiagnosesCompanion.insert(
                id: id,
                plantId: plantId,
                photoPath: photoPath,
                symptomSummary: symptomSummary,
                diagnosisTitle: diagnosisTitle,
                causeCategory: causeCategory,
                severity: severity,
                treatmentPlan: treatmentPlan,
                status: status,
                diagnosedAt: diagnosedAt,
                resolvedAt: resolvedAt,
              ),
          withReferenceMapper: (p0) => p0
              .map(
                (e) => (
                  e.readTable<$HealthDiagnosesTable, HealthDiagnose>(table),
                  $$HealthDiagnosesTableReferences(db, table, e),
                ),
              )
              .toList(),
          prefetchHooksCallback: ({plantId = false}) {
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
                    if (plantId) {
                      state = state.withJoin(
                        currentTable: table,
                        currentColumn: table.plantId,
                        referencedTable: $$HealthDiagnosesTableReferences
                            ._plantIdTable(db),
                        referencedColumn: $$HealthDiagnosesTableReferences
                            ._plantIdTable(db)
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

typedef $$HealthDiagnosesTableProcessedTableManager =
    ProcessedTableManager<
      _$AppDatabase,
      $HealthDiagnosesTable,
      HealthDiagnose,
      $$HealthDiagnosesTableFilterComposer,
      $$HealthDiagnosesTableOrderingComposer,
      $$HealthDiagnosesTableAnnotationComposer,
      $$HealthDiagnosesTableCreateCompanionBuilder,
      $$HealthDiagnosesTableUpdateCompanionBuilder,
      (HealthDiagnose, $$HealthDiagnosesTableReferences),
      HealthDiagnose,
      PrefetchHooks Function({bool plantId})
    >;

class $AppDatabaseManager {
  final _$AppDatabase _db;
  $AppDatabaseManager(this._db);
  $$SpacesTableTableManager get spaces =>
      $$SpacesTableTableManager(_db, _db.spaces);
  $$SoilMixesTableTableManager get soilMixes =>
      $$SoilMixesTableTableManager(_db, _db.soilMixes);
  $$SoilMixIngredientsTableTableManager get soilMixIngredients =>
      $$SoilMixIngredientsTableTableManager(_db, _db.soilMixIngredients);
  $$FertilizersTableTableManager get fertilizers =>
      $$FertilizersTableTableManager(_db, _db.fertilizers);
  $$PlantsTableTableManager get plants =>
      $$PlantsTableTableManager(_db, _db.plants);
  $$CareSchedulesTableTableManager get careSchedules =>
      $$CareSchedulesTableTableManager(_db, _db.careSchedules);
  $$CareLogsTableTableManager get careLogs =>
      $$CareLogsTableTableManager(_db, _db.careLogs);
  $$GrowthPhotosTableTableManager get growthPhotos =>
      $$GrowthPhotosTableTableManager(_db, _db.growthPhotos);
  $$PropagationsTableTableManager get propagations =>
      $$PropagationsTableTableManager(_db, _db.propagations);
  $$WishlistItemsTableTableManager get wishlistItems =>
      $$WishlistItemsTableTableManager(_db, _db.wishlistItems);
  $$HealthDiagnosesTableTableManager get healthDiagnoses =>
      $$HealthDiagnosesTableTableManager(_db, _db.healthDiagnoses);
}
