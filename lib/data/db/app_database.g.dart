// GENERATED CODE - DO NOT MODIFY BY HAND

part of 'app_database.dart';

// ignore_for_file: type=lint
class $SleepPlansTable extends SleepPlans
    with TableInfo<$SleepPlansTable, SleepPlanRow> {
  @override
  final GeneratedDatabase attachedDatabase;
  final String? _alias;
  $SleepPlansTable(this.attachedDatabase, [this._alias]);
  static const VerificationMeta _weekdayMeta = const VerificationMeta(
    'weekday',
  );
  @override
  late final GeneratedColumn<int> weekday = GeneratedColumn<int>(
    'weekday',
    aliasedName,
    false,
    type: DriftSqlType.int,
    requiredDuringInsert: false,
  );
  static const VerificationMeta _bedtimeMeta = const VerificationMeta(
    'bedtime',
  );
  @override
  late final GeneratedColumn<int> bedtime = GeneratedColumn<int>(
    'bedtime',
    aliasedName,
    false,
    type: DriftSqlType.int,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _wakeTimeMeta = const VerificationMeta(
    'wakeTime',
  );
  @override
  late final GeneratedColumn<int> wakeTime = GeneratedColumn<int>(
    'wake_time',
    aliasedName,
    false,
    type: DriftSqlType.int,
    requiredDuringInsert: true,
  );
  @override
  List<GeneratedColumn> get $columns => [weekday, bedtime, wakeTime];
  @override
  String get aliasedName => _alias ?? actualTableName;
  @override
  String get actualTableName => $name;
  static const String $name = 'sleep_plans';
  @override
  VerificationContext validateIntegrity(
    Insertable<SleepPlanRow> instance, {
    bool isInserting = false,
  }) {
    final context = VerificationContext();
    final data = instance.toColumns(true);
    if (data.containsKey('weekday')) {
      context.handle(
        _weekdayMeta,
        weekday.isAcceptableOrUnknown(data['weekday']!, _weekdayMeta),
      );
    }
    if (data.containsKey('bedtime')) {
      context.handle(
        _bedtimeMeta,
        bedtime.isAcceptableOrUnknown(data['bedtime']!, _bedtimeMeta),
      );
    } else if (isInserting) {
      context.missing(_bedtimeMeta);
    }
    if (data.containsKey('wake_time')) {
      context.handle(
        _wakeTimeMeta,
        wakeTime.isAcceptableOrUnknown(data['wake_time']!, _wakeTimeMeta),
      );
    } else if (isInserting) {
      context.missing(_wakeTimeMeta);
    }
    return context;
  }

  @override
  Set<GeneratedColumn> get $primaryKey => {weekday};
  @override
  SleepPlanRow map(Map<String, dynamic> data, {String? tablePrefix}) {
    final effectivePrefix = tablePrefix != null ? '$tablePrefix.' : '';
    return SleepPlanRow(
      weekday: attachedDatabase.typeMapping.read(
        DriftSqlType.int,
        data['${effectivePrefix}weekday'],
      )!,
      bedtime: attachedDatabase.typeMapping.read(
        DriftSqlType.int,
        data['${effectivePrefix}bedtime'],
      )!,
      wakeTime: attachedDatabase.typeMapping.read(
        DriftSqlType.int,
        data['${effectivePrefix}wake_time'],
      )!,
    );
  }

  @override
  $SleepPlansTable createAlias(String alias) {
    return $SleepPlansTable(attachedDatabase, alias);
  }

  @override
  bool get isStrict => true;
}

class SleepPlanRow extends DataClass implements Insertable<SleepPlanRow> {
  /// From [DateTime.monday] to [DateTime.sunday].
  final int weekday;

  /// Wall-clock times, in minutes since midnight.
  final int bedtime;
  final int wakeTime;
  const SleepPlanRow({
    required this.weekday,
    required this.bedtime,
    required this.wakeTime,
  });
  @override
  Map<String, Expression> toColumns(bool nullToAbsent) {
    final map = <String, Expression>{};
    map['weekday'] = Variable<int>(weekday);
    map['bedtime'] = Variable<int>(bedtime);
    map['wake_time'] = Variable<int>(wakeTime);
    return map;
  }

  SleepPlansCompanion toCompanion(bool nullToAbsent) {
    return SleepPlansCompanion(
      weekday: Value(weekday),
      bedtime: Value(bedtime),
      wakeTime: Value(wakeTime),
    );
  }

  factory SleepPlanRow.fromJson(
    Map<String, dynamic> json, {
    ValueSerializer? serializer,
  }) {
    serializer ??= driftRuntimeOptions.defaultSerializer;
    return SleepPlanRow(
      weekday: serializer.fromJson<int>(json['weekday']),
      bedtime: serializer.fromJson<int>(json['bedtime']),
      wakeTime: serializer.fromJson<int>(json['wakeTime']),
    );
  }
  @override
  Map<String, dynamic> toJson({ValueSerializer? serializer}) {
    serializer ??= driftRuntimeOptions.defaultSerializer;
    return <String, dynamic>{
      'weekday': serializer.toJson<int>(weekday),
      'bedtime': serializer.toJson<int>(bedtime),
      'wakeTime': serializer.toJson<int>(wakeTime),
    };
  }

  SleepPlanRow copyWith({int? weekday, int? bedtime, int? wakeTime}) =>
      SleepPlanRow(
        weekday: weekday ?? this.weekday,
        bedtime: bedtime ?? this.bedtime,
        wakeTime: wakeTime ?? this.wakeTime,
      );
  SleepPlanRow copyWithCompanion(SleepPlansCompanion data) {
    return SleepPlanRow(
      weekday: data.weekday.present ? data.weekday.value : this.weekday,
      bedtime: data.bedtime.present ? data.bedtime.value : this.bedtime,
      wakeTime: data.wakeTime.present ? data.wakeTime.value : this.wakeTime,
    );
  }

  @override
  String toString() {
    return (StringBuffer('SleepPlanRow(')
          ..write('weekday: $weekday, ')
          ..write('bedtime: $bedtime, ')
          ..write('wakeTime: $wakeTime')
          ..write(')'))
        .toString();
  }

  @override
  int get hashCode => Object.hash(weekday, bedtime, wakeTime);
  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      (other is SleepPlanRow &&
          other.weekday == this.weekday &&
          other.bedtime == this.bedtime &&
          other.wakeTime == this.wakeTime);
}

class SleepPlansCompanion extends UpdateCompanion<SleepPlanRow> {
  final Value<int> weekday;
  final Value<int> bedtime;
  final Value<int> wakeTime;
  const SleepPlansCompanion({
    this.weekday = const Value.absent(),
    this.bedtime = const Value.absent(),
    this.wakeTime = const Value.absent(),
  });
  SleepPlansCompanion.insert({
    this.weekday = const Value.absent(),
    required int bedtime,
    required int wakeTime,
  }) : bedtime = Value(bedtime),
       wakeTime = Value(wakeTime);
  static Insertable<SleepPlanRow> custom({
    Expression<int>? weekday,
    Expression<int>? bedtime,
    Expression<int>? wakeTime,
  }) {
    return RawValuesInsertable({
      if (weekday != null) 'weekday': weekday,
      if (bedtime != null) 'bedtime': bedtime,
      if (wakeTime != null) 'wake_time': wakeTime,
    });
  }

  SleepPlansCompanion copyWith({
    Value<int>? weekday,
    Value<int>? bedtime,
    Value<int>? wakeTime,
  }) {
    return SleepPlansCompanion(
      weekday: weekday ?? this.weekday,
      bedtime: bedtime ?? this.bedtime,
      wakeTime: wakeTime ?? this.wakeTime,
    );
  }

  @override
  Map<String, Expression> toColumns(bool nullToAbsent) {
    final map = <String, Expression>{};
    if (weekday.present) {
      map['weekday'] = Variable<int>(weekday.value);
    }
    if (bedtime.present) {
      map['bedtime'] = Variable<int>(bedtime.value);
    }
    if (wakeTime.present) {
      map['wake_time'] = Variable<int>(wakeTime.value);
    }
    return map;
  }

  @override
  String toString() {
    return (StringBuffer('SleepPlansCompanion(')
          ..write('weekday: $weekday, ')
          ..write('bedtime: $bedtime, ')
          ..write('wakeTime: $wakeTime')
          ..write(')'))
        .toString();
  }
}

class $NightsTable extends Nights with TableInfo<$NightsTable, NightRow> {
  @override
  final GeneratedDatabase attachedDatabase;
  final String? _alias;
  $NightsTable(this.attachedDatabase, [this._alias]);
  static const VerificationMeta _idMeta = const VerificationMeta('id');
  @override
  late final GeneratedColumn<String> id = GeneratedColumn<String>(
    'id',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: true,
  );
  @override
  late final GeneratedColumnWithTypeConverter<LocalDate, String> date =
      GeneratedColumn<String>(
        'date',
        aliasedName,
        false,
        type: DriftSqlType.string,
        requiredDuringInsert: true,
      ).withConverter<LocalDate>($NightsTable.$converterdate);
  @override
  late final GeneratedColumnWithTypeConverter<DateTime, int> bedtime =
      GeneratedColumn<int>(
        'bedtime',
        aliasedName,
        false,
        type: DriftSqlType.int,
        requiredDuringInsert: true,
      ).withConverter<DateTime>($NightsTable.$converterbedtime);
  @override
  late final GeneratedColumnWithTypeConverter<DateTime, int> wakeTime =
      GeneratedColumn<int>(
        'wake_time',
        aliasedName,
        false,
        type: DriftSqlType.int,
        requiredDuringInsert: true,
      ).withConverter<DateTime>($NightsTable.$converterwakeTime);
  @override
  late final GeneratedColumnWithTypeConverter<Duration, int> bedtimeOffset =
      GeneratedColumn<int>(
        'bedtime_offset',
        aliasedName,
        false,
        type: DriftSqlType.int,
        requiredDuringInsert: true,
      ).withConverter<Duration>($NightsTable.$converterbedtimeOffset);
  @override
  late final GeneratedColumnWithTypeConverter<Duration, int> wakeOffset =
      GeneratedColumn<int>(
        'wake_offset',
        aliasedName,
        false,
        type: DriftSqlType.int,
        requiredDuringInsert: true,
      ).withConverter<Duration>($NightsTable.$converterwakeOffset);
  @override
  List<GeneratedColumn> get $columns => [
    id,
    date,
    bedtime,
    wakeTime,
    bedtimeOffset,
    wakeOffset,
  ];
  @override
  String get aliasedName => _alias ?? actualTableName;
  @override
  String get actualTableName => $name;
  static const String $name = 'nights';
  @override
  VerificationContext validateIntegrity(
    Insertable<NightRow> instance, {
    bool isInserting = false,
  }) {
    final context = VerificationContext();
    final data = instance.toColumns(true);
    if (data.containsKey('id')) {
      context.handle(_idMeta, id.isAcceptableOrUnknown(data['id']!, _idMeta));
    } else if (isInserting) {
      context.missing(_idMeta);
    }
    return context;
  }

  @override
  Set<GeneratedColumn> get $primaryKey => {id};
  @override
  NightRow map(Map<String, dynamic> data, {String? tablePrefix}) {
    final effectivePrefix = tablePrefix != null ? '$tablePrefix.' : '';
    return NightRow(
      id: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}id'],
      )!,
      date: $NightsTable.$converterdate.fromSql(
        attachedDatabase.typeMapping.read(
          DriftSqlType.string,
          data['${effectivePrefix}date'],
        )!,
      ),
      bedtime: $NightsTable.$converterbedtime.fromSql(
        attachedDatabase.typeMapping.read(
          DriftSqlType.int,
          data['${effectivePrefix}bedtime'],
        )!,
      ),
      wakeTime: $NightsTable.$converterwakeTime.fromSql(
        attachedDatabase.typeMapping.read(
          DriftSqlType.int,
          data['${effectivePrefix}wake_time'],
        )!,
      ),
      bedtimeOffset: $NightsTable.$converterbedtimeOffset.fromSql(
        attachedDatabase.typeMapping.read(
          DriftSqlType.int,
          data['${effectivePrefix}bedtime_offset'],
        )!,
      ),
      wakeOffset: $NightsTable.$converterwakeOffset.fromSql(
        attachedDatabase.typeMapping.read(
          DriftSqlType.int,
          data['${effectivePrefix}wake_offset'],
        )!,
      ),
    );
  }

  @override
  $NightsTable createAlias(String alias) {
    return $NightsTable(attachedDatabase, alias);
  }

  static TypeConverter<LocalDate, String> $converterdate =
      const LocalDateConverter();
  static TypeConverter<DateTime, int> $converterbedtime = const UtcConverter();
  static TypeConverter<DateTime, int> $converterwakeTime = const UtcConverter();
  static TypeConverter<Duration, int> $converterbedtimeOffset =
      const DurationConverter();
  static TypeConverter<Duration, int> $converterwakeOffset =
      const DurationConverter();
  @override
  bool get isStrict => true;
}

class NightRow extends DataClass implements Insertable<NightRow> {
  final String id;
  final LocalDate date;
  final DateTime bedtime;
  final DateTime wakeTime;
  final Duration bedtimeOffset;
  final Duration wakeOffset;
  const NightRow({
    required this.id,
    required this.date,
    required this.bedtime,
    required this.wakeTime,
    required this.bedtimeOffset,
    required this.wakeOffset,
  });
  @override
  Map<String, Expression> toColumns(bool nullToAbsent) {
    final map = <String, Expression>{};
    map['id'] = Variable<String>(id);
    {
      map['date'] = Variable<String>($NightsTable.$converterdate.toSql(date));
    }
    {
      map['bedtime'] = Variable<int>(
        $NightsTable.$converterbedtime.toSql(bedtime),
      );
    }
    {
      map['wake_time'] = Variable<int>(
        $NightsTable.$converterwakeTime.toSql(wakeTime),
      );
    }
    {
      map['bedtime_offset'] = Variable<int>(
        $NightsTable.$converterbedtimeOffset.toSql(bedtimeOffset),
      );
    }
    {
      map['wake_offset'] = Variable<int>(
        $NightsTable.$converterwakeOffset.toSql(wakeOffset),
      );
    }
    return map;
  }

  NightsCompanion toCompanion(bool nullToAbsent) {
    return NightsCompanion(
      id: Value(id),
      date: Value(date),
      bedtime: Value(bedtime),
      wakeTime: Value(wakeTime),
      bedtimeOffset: Value(bedtimeOffset),
      wakeOffset: Value(wakeOffset),
    );
  }

  factory NightRow.fromJson(
    Map<String, dynamic> json, {
    ValueSerializer? serializer,
  }) {
    serializer ??= driftRuntimeOptions.defaultSerializer;
    return NightRow(
      id: serializer.fromJson<String>(json['id']),
      date: serializer.fromJson<LocalDate>(json['date']),
      bedtime: serializer.fromJson<DateTime>(json['bedtime']),
      wakeTime: serializer.fromJson<DateTime>(json['wakeTime']),
      bedtimeOffset: serializer.fromJson<Duration>(json['bedtimeOffset']),
      wakeOffset: serializer.fromJson<Duration>(json['wakeOffset']),
    );
  }
  @override
  Map<String, dynamic> toJson({ValueSerializer? serializer}) {
    serializer ??= driftRuntimeOptions.defaultSerializer;
    return <String, dynamic>{
      'id': serializer.toJson<String>(id),
      'date': serializer.toJson<LocalDate>(date),
      'bedtime': serializer.toJson<DateTime>(bedtime),
      'wakeTime': serializer.toJson<DateTime>(wakeTime),
      'bedtimeOffset': serializer.toJson<Duration>(bedtimeOffset),
      'wakeOffset': serializer.toJson<Duration>(wakeOffset),
    };
  }

  NightRow copyWith({
    String? id,
    LocalDate? date,
    DateTime? bedtime,
    DateTime? wakeTime,
    Duration? bedtimeOffset,
    Duration? wakeOffset,
  }) => NightRow(
    id: id ?? this.id,
    date: date ?? this.date,
    bedtime: bedtime ?? this.bedtime,
    wakeTime: wakeTime ?? this.wakeTime,
    bedtimeOffset: bedtimeOffset ?? this.bedtimeOffset,
    wakeOffset: wakeOffset ?? this.wakeOffset,
  );
  NightRow copyWithCompanion(NightsCompanion data) {
    return NightRow(
      id: data.id.present ? data.id.value : this.id,
      date: data.date.present ? data.date.value : this.date,
      bedtime: data.bedtime.present ? data.bedtime.value : this.bedtime,
      wakeTime: data.wakeTime.present ? data.wakeTime.value : this.wakeTime,
      bedtimeOffset: data.bedtimeOffset.present
          ? data.bedtimeOffset.value
          : this.bedtimeOffset,
      wakeOffset: data.wakeOffset.present
          ? data.wakeOffset.value
          : this.wakeOffset,
    );
  }

  @override
  String toString() {
    return (StringBuffer('NightRow(')
          ..write('id: $id, ')
          ..write('date: $date, ')
          ..write('bedtime: $bedtime, ')
          ..write('wakeTime: $wakeTime, ')
          ..write('bedtimeOffset: $bedtimeOffset, ')
          ..write('wakeOffset: $wakeOffset')
          ..write(')'))
        .toString();
  }

  @override
  int get hashCode =>
      Object.hash(id, date, bedtime, wakeTime, bedtimeOffset, wakeOffset);
  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      (other is NightRow &&
          other.id == this.id &&
          other.date == this.date &&
          other.bedtime == this.bedtime &&
          other.wakeTime == this.wakeTime &&
          other.bedtimeOffset == this.bedtimeOffset &&
          other.wakeOffset == this.wakeOffset);
}

class NightsCompanion extends UpdateCompanion<NightRow> {
  final Value<String> id;
  final Value<LocalDate> date;
  final Value<DateTime> bedtime;
  final Value<DateTime> wakeTime;
  final Value<Duration> bedtimeOffset;
  final Value<Duration> wakeOffset;
  final Value<int> rowid;
  const NightsCompanion({
    this.id = const Value.absent(),
    this.date = const Value.absent(),
    this.bedtime = const Value.absent(),
    this.wakeTime = const Value.absent(),
    this.bedtimeOffset = const Value.absent(),
    this.wakeOffset = const Value.absent(),
    this.rowid = const Value.absent(),
  });
  NightsCompanion.insert({
    required String id,
    required LocalDate date,
    required DateTime bedtime,
    required DateTime wakeTime,
    required Duration bedtimeOffset,
    required Duration wakeOffset,
    this.rowid = const Value.absent(),
  }) : id = Value(id),
       date = Value(date),
       bedtime = Value(bedtime),
       wakeTime = Value(wakeTime),
       bedtimeOffset = Value(bedtimeOffset),
       wakeOffset = Value(wakeOffset);
  static Insertable<NightRow> custom({
    Expression<String>? id,
    Expression<String>? date,
    Expression<int>? bedtime,
    Expression<int>? wakeTime,
    Expression<int>? bedtimeOffset,
    Expression<int>? wakeOffset,
    Expression<int>? rowid,
  }) {
    return RawValuesInsertable({
      if (id != null) 'id': id,
      if (date != null) 'date': date,
      if (bedtime != null) 'bedtime': bedtime,
      if (wakeTime != null) 'wake_time': wakeTime,
      if (bedtimeOffset != null) 'bedtime_offset': bedtimeOffset,
      if (wakeOffset != null) 'wake_offset': wakeOffset,
      if (rowid != null) 'rowid': rowid,
    });
  }

  NightsCompanion copyWith({
    Value<String>? id,
    Value<LocalDate>? date,
    Value<DateTime>? bedtime,
    Value<DateTime>? wakeTime,
    Value<Duration>? bedtimeOffset,
    Value<Duration>? wakeOffset,
    Value<int>? rowid,
  }) {
    return NightsCompanion(
      id: id ?? this.id,
      date: date ?? this.date,
      bedtime: bedtime ?? this.bedtime,
      wakeTime: wakeTime ?? this.wakeTime,
      bedtimeOffset: bedtimeOffset ?? this.bedtimeOffset,
      wakeOffset: wakeOffset ?? this.wakeOffset,
      rowid: rowid ?? this.rowid,
    );
  }

  @override
  Map<String, Expression> toColumns(bool nullToAbsent) {
    final map = <String, Expression>{};
    if (id.present) {
      map['id'] = Variable<String>(id.value);
    }
    if (date.present) {
      map['date'] = Variable<String>(
        $NightsTable.$converterdate.toSql(date.value),
      );
    }
    if (bedtime.present) {
      map['bedtime'] = Variable<int>(
        $NightsTable.$converterbedtime.toSql(bedtime.value),
      );
    }
    if (wakeTime.present) {
      map['wake_time'] = Variable<int>(
        $NightsTable.$converterwakeTime.toSql(wakeTime.value),
      );
    }
    if (bedtimeOffset.present) {
      map['bedtime_offset'] = Variable<int>(
        $NightsTable.$converterbedtimeOffset.toSql(bedtimeOffset.value),
      );
    }
    if (wakeOffset.present) {
      map['wake_offset'] = Variable<int>(
        $NightsTable.$converterwakeOffset.toSql(wakeOffset.value),
      );
    }
    if (rowid.present) {
      map['rowid'] = Variable<int>(rowid.value);
    }
    return map;
  }

  @override
  String toString() {
    return (StringBuffer('NightsCompanion(')
          ..write('id: $id, ')
          ..write('date: $date, ')
          ..write('bedtime: $bedtime, ')
          ..write('wakeTime: $wakeTime, ')
          ..write('bedtimeOffset: $bedtimeOffset, ')
          ..write('wakeOffset: $wakeOffset, ')
          ..write('rowid: $rowid')
          ..write(')'))
        .toString();
  }
}

class $OpenStretchesTable extends OpenStretches
    with TableInfo<$OpenStretchesTable, OpenStretchRow> {
  @override
  final GeneratedDatabase attachedDatabase;
  final String? _alias;
  $OpenStretchesTable(this.attachedDatabase, [this._alias]);
  static const VerificationMeta _nightIdMeta = const VerificationMeta(
    'nightId',
  );
  @override
  late final GeneratedColumn<String> nightId = GeneratedColumn<String>(
    'night_id',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: true,
    defaultConstraints: GeneratedColumn.constraintIsAlways(
      'REFERENCES nights (id) ON DELETE CASCADE',
    ),
  );
  static const VerificationMeta _positionMeta = const VerificationMeta(
    'position',
  );
  @override
  late final GeneratedColumn<int> position = GeneratedColumn<int>(
    'position',
    aliasedName,
    false,
    type: DriftSqlType.int,
    requiredDuringInsert: true,
  );
  @override
  late final GeneratedColumnWithTypeConverter<DateTime, int> openedAt =
      GeneratedColumn<int>(
        'opened_at',
        aliasedName,
        false,
        type: DriftSqlType.int,
        requiredDuringInsert: true,
      ).withConverter<DateTime>($OpenStretchesTable.$converteropenedAt);
  @override
  late final GeneratedColumnWithTypeConverter<DateTime?, int> closedAt =
      GeneratedColumn<int>(
        'closed_at',
        aliasedName,
        true,
        type: DriftSqlType.int,
        requiredDuringInsert: false,
      ).withConverter<DateTime?>($OpenStretchesTable.$converterclosedAtn);
  @override
  List<GeneratedColumn> get $columns => [nightId, position, openedAt, closedAt];
  @override
  String get aliasedName => _alias ?? actualTableName;
  @override
  String get actualTableName => $name;
  static const String $name = 'open_stretches';
  @override
  VerificationContext validateIntegrity(
    Insertable<OpenStretchRow> instance, {
    bool isInserting = false,
  }) {
    final context = VerificationContext();
    final data = instance.toColumns(true);
    if (data.containsKey('night_id')) {
      context.handle(
        _nightIdMeta,
        nightId.isAcceptableOrUnknown(data['night_id']!, _nightIdMeta),
      );
    } else if (isInserting) {
      context.missing(_nightIdMeta);
    }
    if (data.containsKey('position')) {
      context.handle(
        _positionMeta,
        position.isAcceptableOrUnknown(data['position']!, _positionMeta),
      );
    } else if (isInserting) {
      context.missing(_positionMeta);
    }
    return context;
  }

  @override
  Set<GeneratedColumn> get $primaryKey => {nightId, position};
  @override
  OpenStretchRow map(Map<String, dynamic> data, {String? tablePrefix}) {
    final effectivePrefix = tablePrefix != null ? '$tablePrefix.' : '';
    return OpenStretchRow(
      nightId: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}night_id'],
      )!,
      position: attachedDatabase.typeMapping.read(
        DriftSqlType.int,
        data['${effectivePrefix}position'],
      )!,
      openedAt: $OpenStretchesTable.$converteropenedAt.fromSql(
        attachedDatabase.typeMapping.read(
          DriftSqlType.int,
          data['${effectivePrefix}opened_at'],
        )!,
      ),
      closedAt: $OpenStretchesTable.$converterclosedAtn.fromSql(
        attachedDatabase.typeMapping.read(
          DriftSqlType.int,
          data['${effectivePrefix}closed_at'],
        ),
      ),
    );
  }

  @override
  $OpenStretchesTable createAlias(String alias) {
    return $OpenStretchesTable(attachedDatabase, alias);
  }

  static TypeConverter<DateTime, int> $converteropenedAt = const UtcConverter();
  static TypeConverter<DateTime, int> $converterclosedAt = const UtcConverter();
  static TypeConverter<DateTime?, int?> $converterclosedAtn =
      NullAwareTypeConverter.wrap($converterclosedAt);
  @override
  bool get isStrict => true;
}

class OpenStretchRow extends DataClass implements Insertable<OpenStretchRow> {
  final String nightId;
  final int position;
  final DateTime openedAt;

  /// Null while the inn is still open.
  final DateTime? closedAt;
  const OpenStretchRow({
    required this.nightId,
    required this.position,
    required this.openedAt,
    this.closedAt,
  });
  @override
  Map<String, Expression> toColumns(bool nullToAbsent) {
    final map = <String, Expression>{};
    map['night_id'] = Variable<String>(nightId);
    map['position'] = Variable<int>(position);
    {
      map['opened_at'] = Variable<int>(
        $OpenStretchesTable.$converteropenedAt.toSql(openedAt),
      );
    }
    if (!nullToAbsent || closedAt != null) {
      map['closed_at'] = Variable<int>(
        $OpenStretchesTable.$converterclosedAtn.toSql(closedAt),
      );
    }
    return map;
  }

  OpenStretchesCompanion toCompanion(bool nullToAbsent) {
    return OpenStretchesCompanion(
      nightId: Value(nightId),
      position: Value(position),
      openedAt: Value(openedAt),
      closedAt: closedAt == null && nullToAbsent
          ? const Value.absent()
          : Value(closedAt),
    );
  }

  factory OpenStretchRow.fromJson(
    Map<String, dynamic> json, {
    ValueSerializer? serializer,
  }) {
    serializer ??= driftRuntimeOptions.defaultSerializer;
    return OpenStretchRow(
      nightId: serializer.fromJson<String>(json['nightId']),
      position: serializer.fromJson<int>(json['position']),
      openedAt: serializer.fromJson<DateTime>(json['openedAt']),
      closedAt: serializer.fromJson<DateTime?>(json['closedAt']),
    );
  }
  @override
  Map<String, dynamic> toJson({ValueSerializer? serializer}) {
    serializer ??= driftRuntimeOptions.defaultSerializer;
    return <String, dynamic>{
      'nightId': serializer.toJson<String>(nightId),
      'position': serializer.toJson<int>(position),
      'openedAt': serializer.toJson<DateTime>(openedAt),
      'closedAt': serializer.toJson<DateTime?>(closedAt),
    };
  }

  OpenStretchRow copyWith({
    String? nightId,
    int? position,
    DateTime? openedAt,
    Value<DateTime?> closedAt = const Value.absent(),
  }) => OpenStretchRow(
    nightId: nightId ?? this.nightId,
    position: position ?? this.position,
    openedAt: openedAt ?? this.openedAt,
    closedAt: closedAt.present ? closedAt.value : this.closedAt,
  );
  OpenStretchRow copyWithCompanion(OpenStretchesCompanion data) {
    return OpenStretchRow(
      nightId: data.nightId.present ? data.nightId.value : this.nightId,
      position: data.position.present ? data.position.value : this.position,
      openedAt: data.openedAt.present ? data.openedAt.value : this.openedAt,
      closedAt: data.closedAt.present ? data.closedAt.value : this.closedAt,
    );
  }

  @override
  String toString() {
    return (StringBuffer('OpenStretchRow(')
          ..write('nightId: $nightId, ')
          ..write('position: $position, ')
          ..write('openedAt: $openedAt, ')
          ..write('closedAt: $closedAt')
          ..write(')'))
        .toString();
  }

  @override
  int get hashCode => Object.hash(nightId, position, openedAt, closedAt);
  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      (other is OpenStretchRow &&
          other.nightId == this.nightId &&
          other.position == this.position &&
          other.openedAt == this.openedAt &&
          other.closedAt == this.closedAt);
}

class OpenStretchesCompanion extends UpdateCompanion<OpenStretchRow> {
  final Value<String> nightId;
  final Value<int> position;
  final Value<DateTime> openedAt;
  final Value<DateTime?> closedAt;
  final Value<int> rowid;
  const OpenStretchesCompanion({
    this.nightId = const Value.absent(),
    this.position = const Value.absent(),
    this.openedAt = const Value.absent(),
    this.closedAt = const Value.absent(),
    this.rowid = const Value.absent(),
  });
  OpenStretchesCompanion.insert({
    required String nightId,
    required int position,
    required DateTime openedAt,
    this.closedAt = const Value.absent(),
    this.rowid = const Value.absent(),
  }) : nightId = Value(nightId),
       position = Value(position),
       openedAt = Value(openedAt);
  static Insertable<OpenStretchRow> custom({
    Expression<String>? nightId,
    Expression<int>? position,
    Expression<int>? openedAt,
    Expression<int>? closedAt,
    Expression<int>? rowid,
  }) {
    return RawValuesInsertable({
      if (nightId != null) 'night_id': nightId,
      if (position != null) 'position': position,
      if (openedAt != null) 'opened_at': openedAt,
      if (closedAt != null) 'closed_at': closedAt,
      if (rowid != null) 'rowid': rowid,
    });
  }

  OpenStretchesCompanion copyWith({
    Value<String>? nightId,
    Value<int>? position,
    Value<DateTime>? openedAt,
    Value<DateTime?>? closedAt,
    Value<int>? rowid,
  }) {
    return OpenStretchesCompanion(
      nightId: nightId ?? this.nightId,
      position: position ?? this.position,
      openedAt: openedAt ?? this.openedAt,
      closedAt: closedAt ?? this.closedAt,
      rowid: rowid ?? this.rowid,
    );
  }

  @override
  Map<String, Expression> toColumns(bool nullToAbsent) {
    final map = <String, Expression>{};
    if (nightId.present) {
      map['night_id'] = Variable<String>(nightId.value);
    }
    if (position.present) {
      map['position'] = Variable<int>(position.value);
    }
    if (openedAt.present) {
      map['opened_at'] = Variable<int>(
        $OpenStretchesTable.$converteropenedAt.toSql(openedAt.value),
      );
    }
    if (closedAt.present) {
      map['closed_at'] = Variable<int>(
        $OpenStretchesTable.$converterclosedAtn.toSql(closedAt.value),
      );
    }
    if (rowid.present) {
      map['rowid'] = Variable<int>(rowid.value);
    }
    return map;
  }

  @override
  String toString() {
    return (StringBuffer('OpenStretchesCompanion(')
          ..write('nightId: $nightId, ')
          ..write('position: $position, ')
          ..write('openedAt: $openedAt, ')
          ..write('closedAt: $closedAt, ')
          ..write('rowid: $rowid')
          ..write(')'))
        .toString();
  }
}

class $NightEventsTable extends NightEvents
    with TableInfo<$NightEventsTable, NightEventRow> {
  @override
  final GeneratedDatabase attachedDatabase;
  final String? _alias;
  $NightEventsTable(this.attachedDatabase, [this._alias]);
  static const VerificationMeta _nightIdMeta = const VerificationMeta(
    'nightId',
  );
  @override
  late final GeneratedColumn<String> nightId = GeneratedColumn<String>(
    'night_id',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: true,
    defaultConstraints: GeneratedColumn.constraintIsAlways(
      'REFERENCES nights (id) ON DELETE CASCADE',
    ),
  );
  static const VerificationMeta _positionMeta = const VerificationMeta(
    'position',
  );
  @override
  late final GeneratedColumn<int> position = GeneratedColumn<int>(
    'position',
    aliasedName,
    false,
    type: DriftSqlType.int,
    requiredDuringInsert: true,
  );
  @override
  late final GeneratedColumnWithTypeConverter<NightEventKind, String> kind =
      GeneratedColumn<String>(
        'kind',
        aliasedName,
        false,
        type: DriftSqlType.string,
        requiredDuringInsert: true,
      ).withConverter<NightEventKind>($NightEventsTable.$converterkind);
  @override
  late final GeneratedColumnWithTypeConverter<DateTime, int> at =
      GeneratedColumn<int>(
        'at',
        aliasedName,
        false,
        type: DriftSqlType.int,
        requiredDuringInsert: true,
      ).withConverter<DateTime>($NightEventsTable.$converterat);
  @override
  List<GeneratedColumn> get $columns => [nightId, position, kind, at];
  @override
  String get aliasedName => _alias ?? actualTableName;
  @override
  String get actualTableName => $name;
  static const String $name = 'night_events';
  @override
  VerificationContext validateIntegrity(
    Insertable<NightEventRow> instance, {
    bool isInserting = false,
  }) {
    final context = VerificationContext();
    final data = instance.toColumns(true);
    if (data.containsKey('night_id')) {
      context.handle(
        _nightIdMeta,
        nightId.isAcceptableOrUnknown(data['night_id']!, _nightIdMeta),
      );
    } else if (isInserting) {
      context.missing(_nightIdMeta);
    }
    if (data.containsKey('position')) {
      context.handle(
        _positionMeta,
        position.isAcceptableOrUnknown(data['position']!, _positionMeta),
      );
    } else if (isInserting) {
      context.missing(_positionMeta);
    }
    return context;
  }

  @override
  Set<GeneratedColumn> get $primaryKey => {nightId, position};
  @override
  NightEventRow map(Map<String, dynamic> data, {String? tablePrefix}) {
    final effectivePrefix = tablePrefix != null ? '$tablePrefix.' : '';
    return NightEventRow(
      nightId: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}night_id'],
      )!,
      position: attachedDatabase.typeMapping.read(
        DriftSqlType.int,
        data['${effectivePrefix}position'],
      )!,
      kind: $NightEventsTable.$converterkind.fromSql(
        attachedDatabase.typeMapping.read(
          DriftSqlType.string,
          data['${effectivePrefix}kind'],
        )!,
      ),
      at: $NightEventsTable.$converterat.fromSql(
        attachedDatabase.typeMapping.read(
          DriftSqlType.int,
          data['${effectivePrefix}at'],
        )!,
      ),
    );
  }

  @override
  $NightEventsTable createAlias(String alias) {
    return $NightEventsTable(attachedDatabase, alias);
  }

  static JsonTypeConverter2<NightEventKind, String, String> $converterkind =
      const EnumNameConverter<NightEventKind>(NightEventKind.values);
  static TypeConverter<DateTime, int> $converterat = const UtcConverter();
  @override
  bool get isStrict => true;
}

class NightEventRow extends DataClass implements Insertable<NightEventRow> {
  final String nightId;
  final int position;
  final NightEventKind kind;
  final DateTime at;
  const NightEventRow({
    required this.nightId,
    required this.position,
    required this.kind,
    required this.at,
  });
  @override
  Map<String, Expression> toColumns(bool nullToAbsent) {
    final map = <String, Expression>{};
    map['night_id'] = Variable<String>(nightId);
    map['position'] = Variable<int>(position);
    {
      map['kind'] = Variable<String>(
        $NightEventsTable.$converterkind.toSql(kind),
      );
    }
    {
      map['at'] = Variable<int>($NightEventsTable.$converterat.toSql(at));
    }
    return map;
  }

  NightEventsCompanion toCompanion(bool nullToAbsent) {
    return NightEventsCompanion(
      nightId: Value(nightId),
      position: Value(position),
      kind: Value(kind),
      at: Value(at),
    );
  }

  factory NightEventRow.fromJson(
    Map<String, dynamic> json, {
    ValueSerializer? serializer,
  }) {
    serializer ??= driftRuntimeOptions.defaultSerializer;
    return NightEventRow(
      nightId: serializer.fromJson<String>(json['nightId']),
      position: serializer.fromJson<int>(json['position']),
      kind: $NightEventsTable.$converterkind.fromJson(
        serializer.fromJson<String>(json['kind']),
      ),
      at: serializer.fromJson<DateTime>(json['at']),
    );
  }
  @override
  Map<String, dynamic> toJson({ValueSerializer? serializer}) {
    serializer ??= driftRuntimeOptions.defaultSerializer;
    return <String, dynamic>{
      'nightId': serializer.toJson<String>(nightId),
      'position': serializer.toJson<int>(position),
      'kind': serializer.toJson<String>(
        $NightEventsTable.$converterkind.toJson(kind),
      ),
      'at': serializer.toJson<DateTime>(at),
    };
  }

  NightEventRow copyWith({
    String? nightId,
    int? position,
    NightEventKind? kind,
    DateTime? at,
  }) => NightEventRow(
    nightId: nightId ?? this.nightId,
    position: position ?? this.position,
    kind: kind ?? this.kind,
    at: at ?? this.at,
  );
  NightEventRow copyWithCompanion(NightEventsCompanion data) {
    return NightEventRow(
      nightId: data.nightId.present ? data.nightId.value : this.nightId,
      position: data.position.present ? data.position.value : this.position,
      kind: data.kind.present ? data.kind.value : this.kind,
      at: data.at.present ? data.at.value : this.at,
    );
  }

  @override
  String toString() {
    return (StringBuffer('NightEventRow(')
          ..write('nightId: $nightId, ')
          ..write('position: $position, ')
          ..write('kind: $kind, ')
          ..write('at: $at')
          ..write(')'))
        .toString();
  }

  @override
  int get hashCode => Object.hash(nightId, position, kind, at);
  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      (other is NightEventRow &&
          other.nightId == this.nightId &&
          other.position == this.position &&
          other.kind == this.kind &&
          other.at == this.at);
}

class NightEventsCompanion extends UpdateCompanion<NightEventRow> {
  final Value<String> nightId;
  final Value<int> position;
  final Value<NightEventKind> kind;
  final Value<DateTime> at;
  final Value<int> rowid;
  const NightEventsCompanion({
    this.nightId = const Value.absent(),
    this.position = const Value.absent(),
    this.kind = const Value.absent(),
    this.at = const Value.absent(),
    this.rowid = const Value.absent(),
  });
  NightEventsCompanion.insert({
    required String nightId,
    required int position,
    required NightEventKind kind,
    required DateTime at,
    this.rowid = const Value.absent(),
  }) : nightId = Value(nightId),
       position = Value(position),
       kind = Value(kind),
       at = Value(at);
  static Insertable<NightEventRow> custom({
    Expression<String>? nightId,
    Expression<int>? position,
    Expression<String>? kind,
    Expression<int>? at,
    Expression<int>? rowid,
  }) {
    return RawValuesInsertable({
      if (nightId != null) 'night_id': nightId,
      if (position != null) 'position': position,
      if (kind != null) 'kind': kind,
      if (at != null) 'at': at,
      if (rowid != null) 'rowid': rowid,
    });
  }

  NightEventsCompanion copyWith({
    Value<String>? nightId,
    Value<int>? position,
    Value<NightEventKind>? kind,
    Value<DateTime>? at,
    Value<int>? rowid,
  }) {
    return NightEventsCompanion(
      nightId: nightId ?? this.nightId,
      position: position ?? this.position,
      kind: kind ?? this.kind,
      at: at ?? this.at,
      rowid: rowid ?? this.rowid,
    );
  }

  @override
  Map<String, Expression> toColumns(bool nullToAbsent) {
    final map = <String, Expression>{};
    if (nightId.present) {
      map['night_id'] = Variable<String>(nightId.value);
    }
    if (position.present) {
      map['position'] = Variable<int>(position.value);
    }
    if (kind.present) {
      map['kind'] = Variable<String>(
        $NightEventsTable.$converterkind.toSql(kind.value),
      );
    }
    if (at.present) {
      map['at'] = Variable<int>($NightEventsTable.$converterat.toSql(at.value));
    }
    if (rowid.present) {
      map['rowid'] = Variable<int>(rowid.value);
    }
    return map;
  }

  @override
  String toString() {
    return (StringBuffer('NightEventsCompanion(')
          ..write('nightId: $nightId, ')
          ..write('position: $position, ')
          ..write('kind: $kind, ')
          ..write('at: $at, ')
          ..write('rowid: $rowid')
          ..write(')'))
        .toString();
  }
}

class $MonsterAttacksTable extends MonsterAttacks
    with TableInfo<$MonsterAttacksTable, MonsterAttackRow> {
  @override
  final GeneratedDatabase attachedDatabase;
  final String? _alias;
  $MonsterAttacksTable(this.attachedDatabase, [this._alias]);
  static const VerificationMeta _nightIdMeta = const VerificationMeta(
    'nightId',
  );
  @override
  late final GeneratedColumn<String> nightId = GeneratedColumn<String>(
    'night_id',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: true,
    defaultConstraints: GeneratedColumn.constraintIsAlways(
      'REFERENCES nights (id) ON DELETE CASCADE',
    ),
  );
  static const VerificationMeta _positionMeta = const VerificationMeta(
    'position',
  );
  @override
  late final GeneratedColumn<int> position = GeneratedColumn<int>(
    'position',
    aliasedName,
    false,
    type: DriftSqlType.int,
    requiredDuringInsert: true,
  );
  @override
  late final GeneratedColumnWithTypeConverter<MonsterKind, String> monster =
      GeneratedColumn<String>(
        'monster',
        aliasedName,
        false,
        type: DriftSqlType.string,
        requiredDuringInsert: true,
      ).withConverter<MonsterKind>($MonsterAttacksTable.$convertermonster);
  @override
  late final GeneratedColumnWithTypeConverter<AreaId, String> area =
      GeneratedColumn<String>(
        'area',
        aliasedName,
        false,
        type: DriftSqlType.string,
        requiredDuringInsert: true,
      ).withConverter<AreaId>($MonsterAttacksTable.$converterarea);
  static const VerificationMeta _damageMeta = const VerificationMeta('damage');
  @override
  late final GeneratedColumn<int> damage = GeneratedColumn<int>(
    'damage',
    aliasedName,
    false,
    type: DriftSqlType.int,
    requiredDuringInsert: true,
  );
  @override
  List<GeneratedColumn> get $columns => [
    nightId,
    position,
    monster,
    area,
    damage,
  ];
  @override
  String get aliasedName => _alias ?? actualTableName;
  @override
  String get actualTableName => $name;
  static const String $name = 'monster_attacks';
  @override
  VerificationContext validateIntegrity(
    Insertable<MonsterAttackRow> instance, {
    bool isInserting = false,
  }) {
    final context = VerificationContext();
    final data = instance.toColumns(true);
    if (data.containsKey('night_id')) {
      context.handle(
        _nightIdMeta,
        nightId.isAcceptableOrUnknown(data['night_id']!, _nightIdMeta),
      );
    } else if (isInserting) {
      context.missing(_nightIdMeta);
    }
    if (data.containsKey('position')) {
      context.handle(
        _positionMeta,
        position.isAcceptableOrUnknown(data['position']!, _positionMeta),
      );
    } else if (isInserting) {
      context.missing(_positionMeta);
    }
    if (data.containsKey('damage')) {
      context.handle(
        _damageMeta,
        damage.isAcceptableOrUnknown(data['damage']!, _damageMeta),
      );
    } else if (isInserting) {
      context.missing(_damageMeta);
    }
    return context;
  }

  @override
  Set<GeneratedColumn> get $primaryKey => {nightId, position};
  @override
  MonsterAttackRow map(Map<String, dynamic> data, {String? tablePrefix}) {
    final effectivePrefix = tablePrefix != null ? '$tablePrefix.' : '';
    return MonsterAttackRow(
      nightId: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}night_id'],
      )!,
      position: attachedDatabase.typeMapping.read(
        DriftSqlType.int,
        data['${effectivePrefix}position'],
      )!,
      monster: $MonsterAttacksTable.$convertermonster.fromSql(
        attachedDatabase.typeMapping.read(
          DriftSqlType.string,
          data['${effectivePrefix}monster'],
        )!,
      ),
      area: $MonsterAttacksTable.$converterarea.fromSql(
        attachedDatabase.typeMapping.read(
          DriftSqlType.string,
          data['${effectivePrefix}area'],
        )!,
      ),
      damage: attachedDatabase.typeMapping.read(
        DriftSqlType.int,
        data['${effectivePrefix}damage'],
      )!,
    );
  }

  @override
  $MonsterAttacksTable createAlias(String alias) {
    return $MonsterAttacksTable(attachedDatabase, alias);
  }

  static JsonTypeConverter2<MonsterKind, String, String> $convertermonster =
      const EnumNameConverter<MonsterKind>(MonsterKind.values);
  static JsonTypeConverter2<AreaId, String, String> $converterarea =
      const EnumNameConverter<AreaId>(AreaId.values);
  @override
  bool get isStrict => true;
}

class MonsterAttackRow extends DataClass
    implements Insertable<MonsterAttackRow> {
  final String nightId;
  final int position;
  final MonsterKind monster;
  final AreaId area;
  final int damage;
  const MonsterAttackRow({
    required this.nightId,
    required this.position,
    required this.monster,
    required this.area,
    required this.damage,
  });
  @override
  Map<String, Expression> toColumns(bool nullToAbsent) {
    final map = <String, Expression>{};
    map['night_id'] = Variable<String>(nightId);
    map['position'] = Variable<int>(position);
    {
      map['monster'] = Variable<String>(
        $MonsterAttacksTable.$convertermonster.toSql(monster),
      );
    }
    {
      map['area'] = Variable<String>(
        $MonsterAttacksTable.$converterarea.toSql(area),
      );
    }
    map['damage'] = Variable<int>(damage);
    return map;
  }

  MonsterAttacksCompanion toCompanion(bool nullToAbsent) {
    return MonsterAttacksCompanion(
      nightId: Value(nightId),
      position: Value(position),
      monster: Value(monster),
      area: Value(area),
      damage: Value(damage),
    );
  }

  factory MonsterAttackRow.fromJson(
    Map<String, dynamic> json, {
    ValueSerializer? serializer,
  }) {
    serializer ??= driftRuntimeOptions.defaultSerializer;
    return MonsterAttackRow(
      nightId: serializer.fromJson<String>(json['nightId']),
      position: serializer.fromJson<int>(json['position']),
      monster: $MonsterAttacksTable.$convertermonster.fromJson(
        serializer.fromJson<String>(json['monster']),
      ),
      area: $MonsterAttacksTable.$converterarea.fromJson(
        serializer.fromJson<String>(json['area']),
      ),
      damage: serializer.fromJson<int>(json['damage']),
    );
  }
  @override
  Map<String, dynamic> toJson({ValueSerializer? serializer}) {
    serializer ??= driftRuntimeOptions.defaultSerializer;
    return <String, dynamic>{
      'nightId': serializer.toJson<String>(nightId),
      'position': serializer.toJson<int>(position),
      'monster': serializer.toJson<String>(
        $MonsterAttacksTable.$convertermonster.toJson(monster),
      ),
      'area': serializer.toJson<String>(
        $MonsterAttacksTable.$converterarea.toJson(area),
      ),
      'damage': serializer.toJson<int>(damage),
    };
  }

  MonsterAttackRow copyWith({
    String? nightId,
    int? position,
    MonsterKind? monster,
    AreaId? area,
    int? damage,
  }) => MonsterAttackRow(
    nightId: nightId ?? this.nightId,
    position: position ?? this.position,
    monster: monster ?? this.monster,
    area: area ?? this.area,
    damage: damage ?? this.damage,
  );
  MonsterAttackRow copyWithCompanion(MonsterAttacksCompanion data) {
    return MonsterAttackRow(
      nightId: data.nightId.present ? data.nightId.value : this.nightId,
      position: data.position.present ? data.position.value : this.position,
      monster: data.monster.present ? data.monster.value : this.monster,
      area: data.area.present ? data.area.value : this.area,
      damage: data.damage.present ? data.damage.value : this.damage,
    );
  }

  @override
  String toString() {
    return (StringBuffer('MonsterAttackRow(')
          ..write('nightId: $nightId, ')
          ..write('position: $position, ')
          ..write('monster: $monster, ')
          ..write('area: $area, ')
          ..write('damage: $damage')
          ..write(')'))
        .toString();
  }

  @override
  int get hashCode => Object.hash(nightId, position, monster, area, damage);
  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      (other is MonsterAttackRow &&
          other.nightId == this.nightId &&
          other.position == this.position &&
          other.monster == this.monster &&
          other.area == this.area &&
          other.damage == this.damage);
}

class MonsterAttacksCompanion extends UpdateCompanion<MonsterAttackRow> {
  final Value<String> nightId;
  final Value<int> position;
  final Value<MonsterKind> monster;
  final Value<AreaId> area;
  final Value<int> damage;
  final Value<int> rowid;
  const MonsterAttacksCompanion({
    this.nightId = const Value.absent(),
    this.position = const Value.absent(),
    this.monster = const Value.absent(),
    this.area = const Value.absent(),
    this.damage = const Value.absent(),
    this.rowid = const Value.absent(),
  });
  MonsterAttacksCompanion.insert({
    required String nightId,
    required int position,
    required MonsterKind monster,
    required AreaId area,
    required int damage,
    this.rowid = const Value.absent(),
  }) : nightId = Value(nightId),
       position = Value(position),
       monster = Value(monster),
       area = Value(area),
       damage = Value(damage);
  static Insertable<MonsterAttackRow> custom({
    Expression<String>? nightId,
    Expression<int>? position,
    Expression<String>? monster,
    Expression<String>? area,
    Expression<int>? damage,
    Expression<int>? rowid,
  }) {
    return RawValuesInsertable({
      if (nightId != null) 'night_id': nightId,
      if (position != null) 'position': position,
      if (monster != null) 'monster': monster,
      if (area != null) 'area': area,
      if (damage != null) 'damage': damage,
      if (rowid != null) 'rowid': rowid,
    });
  }

  MonsterAttacksCompanion copyWith({
    Value<String>? nightId,
    Value<int>? position,
    Value<MonsterKind>? monster,
    Value<AreaId>? area,
    Value<int>? damage,
    Value<int>? rowid,
  }) {
    return MonsterAttacksCompanion(
      nightId: nightId ?? this.nightId,
      position: position ?? this.position,
      monster: monster ?? this.monster,
      area: area ?? this.area,
      damage: damage ?? this.damage,
      rowid: rowid ?? this.rowid,
    );
  }

  @override
  Map<String, Expression> toColumns(bool nullToAbsent) {
    final map = <String, Expression>{};
    if (nightId.present) {
      map['night_id'] = Variable<String>(nightId.value);
    }
    if (position.present) {
      map['position'] = Variable<int>(position.value);
    }
    if (monster.present) {
      map['monster'] = Variable<String>(
        $MonsterAttacksTable.$convertermonster.toSql(monster.value),
      );
    }
    if (area.present) {
      map['area'] = Variable<String>(
        $MonsterAttacksTable.$converterarea.toSql(area.value),
      );
    }
    if (damage.present) {
      map['damage'] = Variable<int>(damage.value);
    }
    if (rowid.present) {
      map['rowid'] = Variable<int>(rowid.value);
    }
    return map;
  }

  @override
  String toString() {
    return (StringBuffer('MonsterAttacksCompanion(')
          ..write('nightId: $nightId, ')
          ..write('position: $position, ')
          ..write('monster: $monster, ')
          ..write('area: $area, ')
          ..write('damage: $damage, ')
          ..write('rowid: $rowid')
          ..write(')'))
        .toString();
  }
}

class $NightResultsTable extends NightResults
    with TableInfo<$NightResultsTable, NightResultRow> {
  @override
  final GeneratedDatabase attachedDatabase;
  final String? _alias;
  $NightResultsTable(this.attachedDatabase, [this._alias]);
  static const VerificationMeta _nightIdMeta = const VerificationMeta(
    'nightId',
  );
  @override
  late final GeneratedColumn<String> nightId = GeneratedColumn<String>(
    'night_id',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: true,
    defaultConstraints: GeneratedColumn.constraintIsAlways(
      'REFERENCES nights (id) ON DELETE CASCADE',
    ),
  );
  static const VerificationMeta _punctualityMeta = const VerificationMeta(
    'punctuality',
  );
  @override
  late final GeneratedColumn<int> punctuality = GeneratedColumn<int>(
    'punctuality',
    aliasedName,
    false,
    type: DriftSqlType.int,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _sleepMeta = const VerificationMeta('sleep');
  @override
  late final GeneratedColumn<int> sleep = GeneratedColumn<int>(
    'sleep',
    aliasedName,
    false,
    type: DriftSqlType.int,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _calmMeta = const VerificationMeta('calm');
  @override
  late final GeneratedColumn<int> calm = GeneratedColumn<int>(
    'calm',
    aliasedName,
    false,
    type: DriftSqlType.int,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _slipsMeta = const VerificationMeta('slips');
  @override
  late final GeneratedColumn<int> slips = GeneratedColumn<int>(
    'slips',
    aliasedName,
    false,
    type: DriftSqlType.int,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _totalMeta = const VerificationMeta('total');
  @override
  late final GeneratedColumn<int> total = GeneratedColumn<int>(
    'total',
    aliasedName,
    false,
    type: DriftSqlType.int,
    requiredDuringInsert: true,
  );
  @override
  late final GeneratedColumnWithTypeConverter<NightGrade, String> grade =
      GeneratedColumn<String>(
        'grade',
        aliasedName,
        false,
        type: DriftSqlType.string,
        requiredDuringInsert: true,
      ).withConverter<NightGrade>($NightResultsTable.$convertergrade);
  static const VerificationMeta _coinsMeta = const VerificationMeta('coins');
  @override
  late final GeneratedColumn<int> coins = GeneratedColumn<int>(
    'coins',
    aliasedName,
    false,
    type: DriftSqlType.int,
    requiredDuringInsert: true,
  );
  @override
  late final GeneratedColumnWithTypeConverter<DateTime, int> settledAt =
      GeneratedColumn<int>(
        'settled_at',
        aliasedName,
        false,
        type: DriftSqlType.int,
        requiredDuringInsert: true,
      ).withConverter<DateTime>($NightResultsTable.$convertersettledAt);
  @override
  List<GeneratedColumn> get $columns => [
    nightId,
    punctuality,
    sleep,
    calm,
    slips,
    total,
    grade,
    coins,
    settledAt,
  ];
  @override
  String get aliasedName => _alias ?? actualTableName;
  @override
  String get actualTableName => $name;
  static const String $name = 'night_results';
  @override
  VerificationContext validateIntegrity(
    Insertable<NightResultRow> instance, {
    bool isInserting = false,
  }) {
    final context = VerificationContext();
    final data = instance.toColumns(true);
    if (data.containsKey('night_id')) {
      context.handle(
        _nightIdMeta,
        nightId.isAcceptableOrUnknown(data['night_id']!, _nightIdMeta),
      );
    } else if (isInserting) {
      context.missing(_nightIdMeta);
    }
    if (data.containsKey('punctuality')) {
      context.handle(
        _punctualityMeta,
        punctuality.isAcceptableOrUnknown(
          data['punctuality']!,
          _punctualityMeta,
        ),
      );
    } else if (isInserting) {
      context.missing(_punctualityMeta);
    }
    if (data.containsKey('sleep')) {
      context.handle(
        _sleepMeta,
        sleep.isAcceptableOrUnknown(data['sleep']!, _sleepMeta),
      );
    } else if (isInserting) {
      context.missing(_sleepMeta);
    }
    if (data.containsKey('calm')) {
      context.handle(
        _calmMeta,
        calm.isAcceptableOrUnknown(data['calm']!, _calmMeta),
      );
    } else if (isInserting) {
      context.missing(_calmMeta);
    }
    if (data.containsKey('slips')) {
      context.handle(
        _slipsMeta,
        slips.isAcceptableOrUnknown(data['slips']!, _slipsMeta),
      );
    } else if (isInserting) {
      context.missing(_slipsMeta);
    }
    if (data.containsKey('total')) {
      context.handle(
        _totalMeta,
        total.isAcceptableOrUnknown(data['total']!, _totalMeta),
      );
    } else if (isInserting) {
      context.missing(_totalMeta);
    }
    if (data.containsKey('coins')) {
      context.handle(
        _coinsMeta,
        coins.isAcceptableOrUnknown(data['coins']!, _coinsMeta),
      );
    } else if (isInserting) {
      context.missing(_coinsMeta);
    }
    return context;
  }

  @override
  Set<GeneratedColumn> get $primaryKey => {nightId};
  @override
  NightResultRow map(Map<String, dynamic> data, {String? tablePrefix}) {
    final effectivePrefix = tablePrefix != null ? '$tablePrefix.' : '';
    return NightResultRow(
      nightId: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}night_id'],
      )!,
      punctuality: attachedDatabase.typeMapping.read(
        DriftSqlType.int,
        data['${effectivePrefix}punctuality'],
      )!,
      sleep: attachedDatabase.typeMapping.read(
        DriftSqlType.int,
        data['${effectivePrefix}sleep'],
      )!,
      calm: attachedDatabase.typeMapping.read(
        DriftSqlType.int,
        data['${effectivePrefix}calm'],
      )!,
      slips: attachedDatabase.typeMapping.read(
        DriftSqlType.int,
        data['${effectivePrefix}slips'],
      )!,
      total: attachedDatabase.typeMapping.read(
        DriftSqlType.int,
        data['${effectivePrefix}total'],
      )!,
      grade: $NightResultsTable.$convertergrade.fromSql(
        attachedDatabase.typeMapping.read(
          DriftSqlType.string,
          data['${effectivePrefix}grade'],
        )!,
      ),
      coins: attachedDatabase.typeMapping.read(
        DriftSqlType.int,
        data['${effectivePrefix}coins'],
      )!,
      settledAt: $NightResultsTable.$convertersettledAt.fromSql(
        attachedDatabase.typeMapping.read(
          DriftSqlType.int,
          data['${effectivePrefix}settled_at'],
        )!,
      ),
    );
  }

  @override
  $NightResultsTable createAlias(String alias) {
    return $NightResultsTable(attachedDatabase, alias);
  }

  static JsonTypeConverter2<NightGrade, String, String> $convertergrade =
      const EnumNameConverter<NightGrade>(NightGrade.values);
  static TypeConverter<DateTime, int> $convertersettledAt =
      const UtcConverter();
  @override
  bool get isStrict => true;
}

class NightResultRow extends DataClass implements Insertable<NightResultRow> {
  final String nightId;
  final int punctuality;
  final int sleep;
  final int calm;
  final int slips;

  /// As they were on that morning. They cannot be worked out again later,
  /// because balancing the game changes how the parts add up.
  final int total;
  final NightGrade grade;
  final int coins;
  final DateTime settledAt;
  const NightResultRow({
    required this.nightId,
    required this.punctuality,
    required this.sleep,
    required this.calm,
    required this.slips,
    required this.total,
    required this.grade,
    required this.coins,
    required this.settledAt,
  });
  @override
  Map<String, Expression> toColumns(bool nullToAbsent) {
    final map = <String, Expression>{};
    map['night_id'] = Variable<String>(nightId);
    map['punctuality'] = Variable<int>(punctuality);
    map['sleep'] = Variable<int>(sleep);
    map['calm'] = Variable<int>(calm);
    map['slips'] = Variable<int>(slips);
    map['total'] = Variable<int>(total);
    {
      map['grade'] = Variable<String>(
        $NightResultsTable.$convertergrade.toSql(grade),
      );
    }
    map['coins'] = Variable<int>(coins);
    {
      map['settled_at'] = Variable<int>(
        $NightResultsTable.$convertersettledAt.toSql(settledAt),
      );
    }
    return map;
  }

  NightResultsCompanion toCompanion(bool nullToAbsent) {
    return NightResultsCompanion(
      nightId: Value(nightId),
      punctuality: Value(punctuality),
      sleep: Value(sleep),
      calm: Value(calm),
      slips: Value(slips),
      total: Value(total),
      grade: Value(grade),
      coins: Value(coins),
      settledAt: Value(settledAt),
    );
  }

  factory NightResultRow.fromJson(
    Map<String, dynamic> json, {
    ValueSerializer? serializer,
  }) {
    serializer ??= driftRuntimeOptions.defaultSerializer;
    return NightResultRow(
      nightId: serializer.fromJson<String>(json['nightId']),
      punctuality: serializer.fromJson<int>(json['punctuality']),
      sleep: serializer.fromJson<int>(json['sleep']),
      calm: serializer.fromJson<int>(json['calm']),
      slips: serializer.fromJson<int>(json['slips']),
      total: serializer.fromJson<int>(json['total']),
      grade: $NightResultsTable.$convertergrade.fromJson(
        serializer.fromJson<String>(json['grade']),
      ),
      coins: serializer.fromJson<int>(json['coins']),
      settledAt: serializer.fromJson<DateTime>(json['settledAt']),
    );
  }
  @override
  Map<String, dynamic> toJson({ValueSerializer? serializer}) {
    serializer ??= driftRuntimeOptions.defaultSerializer;
    return <String, dynamic>{
      'nightId': serializer.toJson<String>(nightId),
      'punctuality': serializer.toJson<int>(punctuality),
      'sleep': serializer.toJson<int>(sleep),
      'calm': serializer.toJson<int>(calm),
      'slips': serializer.toJson<int>(slips),
      'total': serializer.toJson<int>(total),
      'grade': serializer.toJson<String>(
        $NightResultsTable.$convertergrade.toJson(grade),
      ),
      'coins': serializer.toJson<int>(coins),
      'settledAt': serializer.toJson<DateTime>(settledAt),
    };
  }

  NightResultRow copyWith({
    String? nightId,
    int? punctuality,
    int? sleep,
    int? calm,
    int? slips,
    int? total,
    NightGrade? grade,
    int? coins,
    DateTime? settledAt,
  }) => NightResultRow(
    nightId: nightId ?? this.nightId,
    punctuality: punctuality ?? this.punctuality,
    sleep: sleep ?? this.sleep,
    calm: calm ?? this.calm,
    slips: slips ?? this.slips,
    total: total ?? this.total,
    grade: grade ?? this.grade,
    coins: coins ?? this.coins,
    settledAt: settledAt ?? this.settledAt,
  );
  NightResultRow copyWithCompanion(NightResultsCompanion data) {
    return NightResultRow(
      nightId: data.nightId.present ? data.nightId.value : this.nightId,
      punctuality: data.punctuality.present
          ? data.punctuality.value
          : this.punctuality,
      sleep: data.sleep.present ? data.sleep.value : this.sleep,
      calm: data.calm.present ? data.calm.value : this.calm,
      slips: data.slips.present ? data.slips.value : this.slips,
      total: data.total.present ? data.total.value : this.total,
      grade: data.grade.present ? data.grade.value : this.grade,
      coins: data.coins.present ? data.coins.value : this.coins,
      settledAt: data.settledAt.present ? data.settledAt.value : this.settledAt,
    );
  }

  @override
  String toString() {
    return (StringBuffer('NightResultRow(')
          ..write('nightId: $nightId, ')
          ..write('punctuality: $punctuality, ')
          ..write('sleep: $sleep, ')
          ..write('calm: $calm, ')
          ..write('slips: $slips, ')
          ..write('total: $total, ')
          ..write('grade: $grade, ')
          ..write('coins: $coins, ')
          ..write('settledAt: $settledAt')
          ..write(')'))
        .toString();
  }

  @override
  int get hashCode => Object.hash(
    nightId,
    punctuality,
    sleep,
    calm,
    slips,
    total,
    grade,
    coins,
    settledAt,
  );
  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      (other is NightResultRow &&
          other.nightId == this.nightId &&
          other.punctuality == this.punctuality &&
          other.sleep == this.sleep &&
          other.calm == this.calm &&
          other.slips == this.slips &&
          other.total == this.total &&
          other.grade == this.grade &&
          other.coins == this.coins &&
          other.settledAt == this.settledAt);
}

class NightResultsCompanion extends UpdateCompanion<NightResultRow> {
  final Value<String> nightId;
  final Value<int> punctuality;
  final Value<int> sleep;
  final Value<int> calm;
  final Value<int> slips;
  final Value<int> total;
  final Value<NightGrade> grade;
  final Value<int> coins;
  final Value<DateTime> settledAt;
  final Value<int> rowid;
  const NightResultsCompanion({
    this.nightId = const Value.absent(),
    this.punctuality = const Value.absent(),
    this.sleep = const Value.absent(),
    this.calm = const Value.absent(),
    this.slips = const Value.absent(),
    this.total = const Value.absent(),
    this.grade = const Value.absent(),
    this.coins = const Value.absent(),
    this.settledAt = const Value.absent(),
    this.rowid = const Value.absent(),
  });
  NightResultsCompanion.insert({
    required String nightId,
    required int punctuality,
    required int sleep,
    required int calm,
    required int slips,
    required int total,
    required NightGrade grade,
    required int coins,
    required DateTime settledAt,
    this.rowid = const Value.absent(),
  }) : nightId = Value(nightId),
       punctuality = Value(punctuality),
       sleep = Value(sleep),
       calm = Value(calm),
       slips = Value(slips),
       total = Value(total),
       grade = Value(grade),
       coins = Value(coins),
       settledAt = Value(settledAt);
  static Insertable<NightResultRow> custom({
    Expression<String>? nightId,
    Expression<int>? punctuality,
    Expression<int>? sleep,
    Expression<int>? calm,
    Expression<int>? slips,
    Expression<int>? total,
    Expression<String>? grade,
    Expression<int>? coins,
    Expression<int>? settledAt,
    Expression<int>? rowid,
  }) {
    return RawValuesInsertable({
      if (nightId != null) 'night_id': nightId,
      if (punctuality != null) 'punctuality': punctuality,
      if (sleep != null) 'sleep': sleep,
      if (calm != null) 'calm': calm,
      if (slips != null) 'slips': slips,
      if (total != null) 'total': total,
      if (grade != null) 'grade': grade,
      if (coins != null) 'coins': coins,
      if (settledAt != null) 'settled_at': settledAt,
      if (rowid != null) 'rowid': rowid,
    });
  }

  NightResultsCompanion copyWith({
    Value<String>? nightId,
    Value<int>? punctuality,
    Value<int>? sleep,
    Value<int>? calm,
    Value<int>? slips,
    Value<int>? total,
    Value<NightGrade>? grade,
    Value<int>? coins,
    Value<DateTime>? settledAt,
    Value<int>? rowid,
  }) {
    return NightResultsCompanion(
      nightId: nightId ?? this.nightId,
      punctuality: punctuality ?? this.punctuality,
      sleep: sleep ?? this.sleep,
      calm: calm ?? this.calm,
      slips: slips ?? this.slips,
      total: total ?? this.total,
      grade: grade ?? this.grade,
      coins: coins ?? this.coins,
      settledAt: settledAt ?? this.settledAt,
      rowid: rowid ?? this.rowid,
    );
  }

  @override
  Map<String, Expression> toColumns(bool nullToAbsent) {
    final map = <String, Expression>{};
    if (nightId.present) {
      map['night_id'] = Variable<String>(nightId.value);
    }
    if (punctuality.present) {
      map['punctuality'] = Variable<int>(punctuality.value);
    }
    if (sleep.present) {
      map['sleep'] = Variable<int>(sleep.value);
    }
    if (calm.present) {
      map['calm'] = Variable<int>(calm.value);
    }
    if (slips.present) {
      map['slips'] = Variable<int>(slips.value);
    }
    if (total.present) {
      map['total'] = Variable<int>(total.value);
    }
    if (grade.present) {
      map['grade'] = Variable<String>(
        $NightResultsTable.$convertergrade.toSql(grade.value),
      );
    }
    if (coins.present) {
      map['coins'] = Variable<int>(coins.value);
    }
    if (settledAt.present) {
      map['settled_at'] = Variable<int>(
        $NightResultsTable.$convertersettledAt.toSql(settledAt.value),
      );
    }
    if (rowid.present) {
      map['rowid'] = Variable<int>(rowid.value);
    }
    return map;
  }

  @override
  String toString() {
    return (StringBuffer('NightResultsCompanion(')
          ..write('nightId: $nightId, ')
          ..write('punctuality: $punctuality, ')
          ..write('sleep: $sleep, ')
          ..write('calm: $calm, ')
          ..write('slips: $slips, ')
          ..write('total: $total, ')
          ..write('grade: $grade, ')
          ..write('coins: $coins, ')
          ..write('settledAt: $settledAt, ')
          ..write('rowid: $rowid')
          ..write(')'))
        .toString();
  }
}

class $ArrivalsTable extends Arrivals
    with TableInfo<$ArrivalsTable, ArrivalRow> {
  @override
  final GeneratedDatabase attachedDatabase;
  final String? _alias;
  $ArrivalsTable(this.attachedDatabase, [this._alias]);
  static const VerificationMeta _nightIdMeta = const VerificationMeta(
    'nightId',
  );
  @override
  late final GeneratedColumn<String> nightId = GeneratedColumn<String>(
    'night_id',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: true,
    defaultConstraints: GeneratedColumn.constraintIsAlways(
      'REFERENCES night_results (night_id) ON DELETE CASCADE',
    ),
  );
  static const VerificationMeta _positionMeta = const VerificationMeta(
    'position',
  );
  @override
  late final GeneratedColumn<int> position = GeneratedColumn<int>(
    'position',
    aliasedName,
    false,
    type: DriftSqlType.int,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _guestIdMeta = const VerificationMeta(
    'guestId',
  );
  @override
  late final GeneratedColumn<String> guestId = GeneratedColumn<String>(
    'guest_id',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: true,
  );
  @override
  List<GeneratedColumn> get $columns => [nightId, position, guestId];
  @override
  String get aliasedName => _alias ?? actualTableName;
  @override
  String get actualTableName => $name;
  static const String $name = 'arrivals';
  @override
  VerificationContext validateIntegrity(
    Insertable<ArrivalRow> instance, {
    bool isInserting = false,
  }) {
    final context = VerificationContext();
    final data = instance.toColumns(true);
    if (data.containsKey('night_id')) {
      context.handle(
        _nightIdMeta,
        nightId.isAcceptableOrUnknown(data['night_id']!, _nightIdMeta),
      );
    } else if (isInserting) {
      context.missing(_nightIdMeta);
    }
    if (data.containsKey('position')) {
      context.handle(
        _positionMeta,
        position.isAcceptableOrUnknown(data['position']!, _positionMeta),
      );
    } else if (isInserting) {
      context.missing(_positionMeta);
    }
    if (data.containsKey('guest_id')) {
      context.handle(
        _guestIdMeta,
        guestId.isAcceptableOrUnknown(data['guest_id']!, _guestIdMeta),
      );
    } else if (isInserting) {
      context.missing(_guestIdMeta);
    }
    return context;
  }

  @override
  Set<GeneratedColumn> get $primaryKey => {nightId, position};
  @override
  ArrivalRow map(Map<String, dynamic> data, {String? tablePrefix}) {
    final effectivePrefix = tablePrefix != null ? '$tablePrefix.' : '';
    return ArrivalRow(
      nightId: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}night_id'],
      )!,
      position: attachedDatabase.typeMapping.read(
        DriftSqlType.int,
        data['${effectivePrefix}position'],
      )!,
      guestId: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}guest_id'],
      )!,
    );
  }

  @override
  $ArrivalsTable createAlias(String alias) {
    return $ArrivalsTable(attachedDatabase, alias);
  }

  @override
  bool get isStrict => true;
}

class ArrivalRow extends DataClass implements Insertable<ArrivalRow> {
  final String nightId;
  final int position;
  final String guestId;
  const ArrivalRow({
    required this.nightId,
    required this.position,
    required this.guestId,
  });
  @override
  Map<String, Expression> toColumns(bool nullToAbsent) {
    final map = <String, Expression>{};
    map['night_id'] = Variable<String>(nightId);
    map['position'] = Variable<int>(position);
    map['guest_id'] = Variable<String>(guestId);
    return map;
  }

  ArrivalsCompanion toCompanion(bool nullToAbsent) {
    return ArrivalsCompanion(
      nightId: Value(nightId),
      position: Value(position),
      guestId: Value(guestId),
    );
  }

  factory ArrivalRow.fromJson(
    Map<String, dynamic> json, {
    ValueSerializer? serializer,
  }) {
    serializer ??= driftRuntimeOptions.defaultSerializer;
    return ArrivalRow(
      nightId: serializer.fromJson<String>(json['nightId']),
      position: serializer.fromJson<int>(json['position']),
      guestId: serializer.fromJson<String>(json['guestId']),
    );
  }
  @override
  Map<String, dynamic> toJson({ValueSerializer? serializer}) {
    serializer ??= driftRuntimeOptions.defaultSerializer;
    return <String, dynamic>{
      'nightId': serializer.toJson<String>(nightId),
      'position': serializer.toJson<int>(position),
      'guestId': serializer.toJson<String>(guestId),
    };
  }

  ArrivalRow copyWith({String? nightId, int? position, String? guestId}) =>
      ArrivalRow(
        nightId: nightId ?? this.nightId,
        position: position ?? this.position,
        guestId: guestId ?? this.guestId,
      );
  ArrivalRow copyWithCompanion(ArrivalsCompanion data) {
    return ArrivalRow(
      nightId: data.nightId.present ? data.nightId.value : this.nightId,
      position: data.position.present ? data.position.value : this.position,
      guestId: data.guestId.present ? data.guestId.value : this.guestId,
    );
  }

  @override
  String toString() {
    return (StringBuffer('ArrivalRow(')
          ..write('nightId: $nightId, ')
          ..write('position: $position, ')
          ..write('guestId: $guestId')
          ..write(')'))
        .toString();
  }

  @override
  int get hashCode => Object.hash(nightId, position, guestId);
  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      (other is ArrivalRow &&
          other.nightId == this.nightId &&
          other.position == this.position &&
          other.guestId == this.guestId);
}

class ArrivalsCompanion extends UpdateCompanion<ArrivalRow> {
  final Value<String> nightId;
  final Value<int> position;
  final Value<String> guestId;
  final Value<int> rowid;
  const ArrivalsCompanion({
    this.nightId = const Value.absent(),
    this.position = const Value.absent(),
    this.guestId = const Value.absent(),
    this.rowid = const Value.absent(),
  });
  ArrivalsCompanion.insert({
    required String nightId,
    required int position,
    required String guestId,
    this.rowid = const Value.absent(),
  }) : nightId = Value(nightId),
       position = Value(position),
       guestId = Value(guestId);
  static Insertable<ArrivalRow> custom({
    Expression<String>? nightId,
    Expression<int>? position,
    Expression<String>? guestId,
    Expression<int>? rowid,
  }) {
    return RawValuesInsertable({
      if (nightId != null) 'night_id': nightId,
      if (position != null) 'position': position,
      if (guestId != null) 'guest_id': guestId,
      if (rowid != null) 'rowid': rowid,
    });
  }

  ArrivalsCompanion copyWith({
    Value<String>? nightId,
    Value<int>? position,
    Value<String>? guestId,
    Value<int>? rowid,
  }) {
    return ArrivalsCompanion(
      nightId: nightId ?? this.nightId,
      position: position ?? this.position,
      guestId: guestId ?? this.guestId,
      rowid: rowid ?? this.rowid,
    );
  }

  @override
  Map<String, Expression> toColumns(bool nullToAbsent) {
    final map = <String, Expression>{};
    if (nightId.present) {
      map['night_id'] = Variable<String>(nightId.value);
    }
    if (position.present) {
      map['position'] = Variable<int>(position.value);
    }
    if (guestId.present) {
      map['guest_id'] = Variable<String>(guestId.value);
    }
    if (rowid.present) {
      map['rowid'] = Variable<int>(rowid.value);
    }
    return map;
  }

  @override
  String toString() {
    return (StringBuffer('ArrivalsCompanion(')
          ..write('nightId: $nightId, ')
          ..write('position: $position, ')
          ..write('guestId: $guestId, ')
          ..write('rowid: $rowid')
          ..write(')'))
        .toString();
  }
}

class $InnsTable extends Inns with TableInfo<$InnsTable, InnRow> {
  @override
  final GeneratedDatabase attachedDatabase;
  final String? _alias;
  $InnsTable(this.attachedDatabase, [this._alias]);
  static const VerificationMeta _idMeta = const VerificationMeta('id');
  @override
  late final GeneratedColumn<String> id = GeneratedColumn<String>(
    'id',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: true,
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
  static const VerificationMeta _seedMeta = const VerificationMeta('seed');
  @override
  late final GeneratedColumn<int> seed = GeneratedColumn<int>(
    'seed',
    aliasedName,
    false,
    type: DriftSqlType.int,
    requiredDuringInsert: true,
  );
  @override
  List<GeneratedColumn> get $columns => [id, name, seed];
  @override
  String get aliasedName => _alias ?? actualTableName;
  @override
  String get actualTableName => $name;
  static const String $name = 'inns';
  @override
  VerificationContext validateIntegrity(
    Insertable<InnRow> instance, {
    bool isInserting = false,
  }) {
    final context = VerificationContext();
    final data = instance.toColumns(true);
    if (data.containsKey('id')) {
      context.handle(_idMeta, id.isAcceptableOrUnknown(data['id']!, _idMeta));
    } else if (isInserting) {
      context.missing(_idMeta);
    }
    if (data.containsKey('name')) {
      context.handle(
        _nameMeta,
        name.isAcceptableOrUnknown(data['name']!, _nameMeta),
      );
    } else if (isInserting) {
      context.missing(_nameMeta);
    }
    if (data.containsKey('seed')) {
      context.handle(
        _seedMeta,
        seed.isAcceptableOrUnknown(data['seed']!, _seedMeta),
      );
    } else if (isInserting) {
      context.missing(_seedMeta);
    }
    return context;
  }

  @override
  Set<GeneratedColumn> get $primaryKey => {id};
  @override
  InnRow map(Map<String, dynamic> data, {String? tablePrefix}) {
    final effectivePrefix = tablePrefix != null ? '$tablePrefix.' : '';
    return InnRow(
      id: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}id'],
      )!,
      name: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}name'],
      )!,
      seed: attachedDatabase.typeMapping.read(
        DriftSqlType.int,
        data['${effectivePrefix}seed'],
      )!,
    );
  }

  @override
  $InnsTable createAlias(String alias) {
    return $InnsTable(attachedDatabase, alias);
  }

  @override
  bool get isStrict => true;
}

class InnRow extends DataClass implements Insertable<InnRow> {
  final String id;
  final String name;
  final int seed;
  const InnRow({required this.id, required this.name, required this.seed});
  @override
  Map<String, Expression> toColumns(bool nullToAbsent) {
    final map = <String, Expression>{};
    map['id'] = Variable<String>(id);
    map['name'] = Variable<String>(name);
    map['seed'] = Variable<int>(seed);
    return map;
  }

  InnsCompanion toCompanion(bool nullToAbsent) {
    return InnsCompanion(id: Value(id), name: Value(name), seed: Value(seed));
  }

  factory InnRow.fromJson(
    Map<String, dynamic> json, {
    ValueSerializer? serializer,
  }) {
    serializer ??= driftRuntimeOptions.defaultSerializer;
    return InnRow(
      id: serializer.fromJson<String>(json['id']),
      name: serializer.fromJson<String>(json['name']),
      seed: serializer.fromJson<int>(json['seed']),
    );
  }
  @override
  Map<String, dynamic> toJson({ValueSerializer? serializer}) {
    serializer ??= driftRuntimeOptions.defaultSerializer;
    return <String, dynamic>{
      'id': serializer.toJson<String>(id),
      'name': serializer.toJson<String>(name),
      'seed': serializer.toJson<int>(seed),
    };
  }

  InnRow copyWith({String? id, String? name, int? seed}) => InnRow(
    id: id ?? this.id,
    name: name ?? this.name,
    seed: seed ?? this.seed,
  );
  InnRow copyWithCompanion(InnsCompanion data) {
    return InnRow(
      id: data.id.present ? data.id.value : this.id,
      name: data.name.present ? data.name.value : this.name,
      seed: data.seed.present ? data.seed.value : this.seed,
    );
  }

  @override
  String toString() {
    return (StringBuffer('InnRow(')
          ..write('id: $id, ')
          ..write('name: $name, ')
          ..write('seed: $seed')
          ..write(')'))
        .toString();
  }

  @override
  int get hashCode => Object.hash(id, name, seed);
  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      (other is InnRow &&
          other.id == this.id &&
          other.name == this.name &&
          other.seed == this.seed);
}

class InnsCompanion extends UpdateCompanion<InnRow> {
  final Value<String> id;
  final Value<String> name;
  final Value<int> seed;
  final Value<int> rowid;
  const InnsCompanion({
    this.id = const Value.absent(),
    this.name = const Value.absent(),
    this.seed = const Value.absent(),
    this.rowid = const Value.absent(),
  });
  InnsCompanion.insert({
    required String id,
    required String name,
    required int seed,
    this.rowid = const Value.absent(),
  }) : id = Value(id),
       name = Value(name),
       seed = Value(seed);
  static Insertable<InnRow> custom({
    Expression<String>? id,
    Expression<String>? name,
    Expression<int>? seed,
    Expression<int>? rowid,
  }) {
    return RawValuesInsertable({
      if (id != null) 'id': id,
      if (name != null) 'name': name,
      if (seed != null) 'seed': seed,
      if (rowid != null) 'rowid': rowid,
    });
  }

  InnsCompanion copyWith({
    Value<String>? id,
    Value<String>? name,
    Value<int>? seed,
    Value<int>? rowid,
  }) {
    return InnsCompanion(
      id: id ?? this.id,
      name: name ?? this.name,
      seed: seed ?? this.seed,
      rowid: rowid ?? this.rowid,
    );
  }

  @override
  Map<String, Expression> toColumns(bool nullToAbsent) {
    final map = <String, Expression>{};
    if (id.present) {
      map['id'] = Variable<String>(id.value);
    }
    if (name.present) {
      map['name'] = Variable<String>(name.value);
    }
    if (seed.present) {
      map['seed'] = Variable<int>(seed.value);
    }
    if (rowid.present) {
      map['rowid'] = Variable<int>(rowid.value);
    }
    return map;
  }

  @override
  String toString() {
    return (StringBuffer('InnsCompanion(')
          ..write('id: $id, ')
          ..write('name: $name, ')
          ..write('seed: $seed, ')
          ..write('rowid: $rowid')
          ..write(')'))
        .toString();
  }
}

class $AreasTable extends Areas with TableInfo<$AreasTable, AreaRow> {
  @override
  final GeneratedDatabase attachedDatabase;
  final String? _alias;
  $AreasTable(this.attachedDatabase, [this._alias]);
  static const VerificationMeta _innIdMeta = const VerificationMeta('innId');
  @override
  late final GeneratedColumn<String> innId = GeneratedColumn<String>(
    'inn_id',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: true,
    defaultConstraints: GeneratedColumn.constraintIsAlways(
      'REFERENCES inns (id)',
    ),
  );
  @override
  late final GeneratedColumnWithTypeConverter<AreaId, String> area =
      GeneratedColumn<String>(
        'area',
        aliasedName,
        false,
        type: DriftSqlType.string,
        requiredDuringInsert: true,
      ).withConverter<AreaId>($AreasTable.$converterarea);
  static const VerificationMeta _levelMeta = const VerificationMeta('level');
  @override
  late final GeneratedColumn<int> level = GeneratedColumn<int>(
    'level',
    aliasedName,
    false,
    type: DriftSqlType.int,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _damageMeta = const VerificationMeta('damage');
  @override
  late final GeneratedColumn<int> damage = GeneratedColumn<int>(
    'damage',
    aliasedName,
    false,
    type: DriftSqlType.int,
    requiredDuringInsert: true,
  );
  @override
  List<GeneratedColumn> get $columns => [innId, area, level, damage];
  @override
  String get aliasedName => _alias ?? actualTableName;
  @override
  String get actualTableName => $name;
  static const String $name = 'areas';
  @override
  VerificationContext validateIntegrity(
    Insertable<AreaRow> instance, {
    bool isInserting = false,
  }) {
    final context = VerificationContext();
    final data = instance.toColumns(true);
    if (data.containsKey('inn_id')) {
      context.handle(
        _innIdMeta,
        innId.isAcceptableOrUnknown(data['inn_id']!, _innIdMeta),
      );
    } else if (isInserting) {
      context.missing(_innIdMeta);
    }
    if (data.containsKey('level')) {
      context.handle(
        _levelMeta,
        level.isAcceptableOrUnknown(data['level']!, _levelMeta),
      );
    } else if (isInserting) {
      context.missing(_levelMeta);
    }
    if (data.containsKey('damage')) {
      context.handle(
        _damageMeta,
        damage.isAcceptableOrUnknown(data['damage']!, _damageMeta),
      );
    } else if (isInserting) {
      context.missing(_damageMeta);
    }
    return context;
  }

  @override
  Set<GeneratedColumn> get $primaryKey => {innId, area};
  @override
  AreaRow map(Map<String, dynamic> data, {String? tablePrefix}) {
    final effectivePrefix = tablePrefix != null ? '$tablePrefix.' : '';
    return AreaRow(
      innId: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}inn_id'],
      )!,
      area: $AreasTable.$converterarea.fromSql(
        attachedDatabase.typeMapping.read(
          DriftSqlType.string,
          data['${effectivePrefix}area'],
        )!,
      ),
      level: attachedDatabase.typeMapping.read(
        DriftSqlType.int,
        data['${effectivePrefix}level'],
      )!,
      damage: attachedDatabase.typeMapping.read(
        DriftSqlType.int,
        data['${effectivePrefix}damage'],
      )!,
    );
  }

  @override
  $AreasTable createAlias(String alias) {
    return $AreasTable(attachedDatabase, alias);
  }

  static JsonTypeConverter2<AreaId, String, String> $converterarea =
      const EnumNameConverter<AreaId>(AreaId.values);
  @override
  bool get isStrict => true;
}

class AreaRow extends DataClass implements Insertable<AreaRow> {
  final String innId;
  final AreaId area;
  final int level;
  final int damage;
  const AreaRow({
    required this.innId,
    required this.area,
    required this.level,
    required this.damage,
  });
  @override
  Map<String, Expression> toColumns(bool nullToAbsent) {
    final map = <String, Expression>{};
    map['inn_id'] = Variable<String>(innId);
    {
      map['area'] = Variable<String>($AreasTable.$converterarea.toSql(area));
    }
    map['level'] = Variable<int>(level);
    map['damage'] = Variable<int>(damage);
    return map;
  }

  AreasCompanion toCompanion(bool nullToAbsent) {
    return AreasCompanion(
      innId: Value(innId),
      area: Value(area),
      level: Value(level),
      damage: Value(damage),
    );
  }

  factory AreaRow.fromJson(
    Map<String, dynamic> json, {
    ValueSerializer? serializer,
  }) {
    serializer ??= driftRuntimeOptions.defaultSerializer;
    return AreaRow(
      innId: serializer.fromJson<String>(json['innId']),
      area: $AreasTable.$converterarea.fromJson(
        serializer.fromJson<String>(json['area']),
      ),
      level: serializer.fromJson<int>(json['level']),
      damage: serializer.fromJson<int>(json['damage']),
    );
  }
  @override
  Map<String, dynamic> toJson({ValueSerializer? serializer}) {
    serializer ??= driftRuntimeOptions.defaultSerializer;
    return <String, dynamic>{
      'innId': serializer.toJson<String>(innId),
      'area': serializer.toJson<String>(
        $AreasTable.$converterarea.toJson(area),
      ),
      'level': serializer.toJson<int>(level),
      'damage': serializer.toJson<int>(damage),
    };
  }

  AreaRow copyWith({String? innId, AreaId? area, int? level, int? damage}) =>
      AreaRow(
        innId: innId ?? this.innId,
        area: area ?? this.area,
        level: level ?? this.level,
        damage: damage ?? this.damage,
      );
  AreaRow copyWithCompanion(AreasCompanion data) {
    return AreaRow(
      innId: data.innId.present ? data.innId.value : this.innId,
      area: data.area.present ? data.area.value : this.area,
      level: data.level.present ? data.level.value : this.level,
      damage: data.damage.present ? data.damage.value : this.damage,
    );
  }

  @override
  String toString() {
    return (StringBuffer('AreaRow(')
          ..write('innId: $innId, ')
          ..write('area: $area, ')
          ..write('level: $level, ')
          ..write('damage: $damage')
          ..write(')'))
        .toString();
  }

  @override
  int get hashCode => Object.hash(innId, area, level, damage);
  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      (other is AreaRow &&
          other.innId == this.innId &&
          other.area == this.area &&
          other.level == this.level &&
          other.damage == this.damage);
}

class AreasCompanion extends UpdateCompanion<AreaRow> {
  final Value<String> innId;
  final Value<AreaId> area;
  final Value<int> level;
  final Value<int> damage;
  final Value<int> rowid;
  const AreasCompanion({
    this.innId = const Value.absent(),
    this.area = const Value.absent(),
    this.level = const Value.absent(),
    this.damage = const Value.absent(),
    this.rowid = const Value.absent(),
  });
  AreasCompanion.insert({
    required String innId,
    required AreaId area,
    required int level,
    required int damage,
    this.rowid = const Value.absent(),
  }) : innId = Value(innId),
       area = Value(area),
       level = Value(level),
       damage = Value(damage);
  static Insertable<AreaRow> custom({
    Expression<String>? innId,
    Expression<String>? area,
    Expression<int>? level,
    Expression<int>? damage,
    Expression<int>? rowid,
  }) {
    return RawValuesInsertable({
      if (innId != null) 'inn_id': innId,
      if (area != null) 'area': area,
      if (level != null) 'level': level,
      if (damage != null) 'damage': damage,
      if (rowid != null) 'rowid': rowid,
    });
  }

  AreasCompanion copyWith({
    Value<String>? innId,
    Value<AreaId>? area,
    Value<int>? level,
    Value<int>? damage,
    Value<int>? rowid,
  }) {
    return AreasCompanion(
      innId: innId ?? this.innId,
      area: area ?? this.area,
      level: level ?? this.level,
      damage: damage ?? this.damage,
      rowid: rowid ?? this.rowid,
    );
  }

  @override
  Map<String, Expression> toColumns(bool nullToAbsent) {
    final map = <String, Expression>{};
    if (innId.present) {
      map['inn_id'] = Variable<String>(innId.value);
    }
    if (area.present) {
      map['area'] = Variable<String>(
        $AreasTable.$converterarea.toSql(area.value),
      );
    }
    if (level.present) {
      map['level'] = Variable<int>(level.value);
    }
    if (damage.present) {
      map['damage'] = Variable<int>(damage.value);
    }
    if (rowid.present) {
      map['rowid'] = Variable<int>(rowid.value);
    }
    return map;
  }

  @override
  String toString() {
    return (StringBuffer('AreasCompanion(')
          ..write('innId: $innId, ')
          ..write('area: $area, ')
          ..write('level: $level, ')
          ..write('damage: $damage, ')
          ..write('rowid: $rowid')
          ..write(')'))
        .toString();
  }
}

class $OwnedDecorationsTable extends OwnedDecorations
    with TableInfo<$OwnedDecorationsTable, OwnedDecorationRow> {
  @override
  final GeneratedDatabase attachedDatabase;
  final String? _alias;
  $OwnedDecorationsTable(this.attachedDatabase, [this._alias]);
  static const VerificationMeta _idMeta = const VerificationMeta('id');
  @override
  late final GeneratedColumn<String> id = GeneratedColumn<String>(
    'id',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _decorationIdMeta = const VerificationMeta(
    'decorationId',
  );
  @override
  late final GeneratedColumn<String> decorationId = GeneratedColumn<String>(
    'decoration_id',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: true,
  );
  @override
  late final GeneratedColumnWithTypeConverter<AreaId?, String> area =
      GeneratedColumn<String>(
        'area',
        aliasedName,
        true,
        type: DriftSqlType.string,
        requiredDuringInsert: false,
      ).withConverter<AreaId?>($OwnedDecorationsTable.$converterarean);
  static const VerificationMeta _xMeta = const VerificationMeta('x');
  @override
  late final GeneratedColumn<int> x = GeneratedColumn<int>(
    'x',
    aliasedName,
    true,
    type: DriftSqlType.int,
    requiredDuringInsert: false,
  );
  static const VerificationMeta _yMeta = const VerificationMeta('y');
  @override
  late final GeneratedColumn<int> y = GeneratedColumn<int>(
    'y',
    aliasedName,
    true,
    type: DriftSqlType.int,
    requiredDuringInsert: false,
  );
  @override
  List<GeneratedColumn> get $columns => [id, decorationId, area, x, y];
  @override
  String get aliasedName => _alias ?? actualTableName;
  @override
  String get actualTableName => $name;
  static const String $name = 'owned_decorations';
  @override
  VerificationContext validateIntegrity(
    Insertable<OwnedDecorationRow> instance, {
    bool isInserting = false,
  }) {
    final context = VerificationContext();
    final data = instance.toColumns(true);
    if (data.containsKey('id')) {
      context.handle(_idMeta, id.isAcceptableOrUnknown(data['id']!, _idMeta));
    } else if (isInserting) {
      context.missing(_idMeta);
    }
    if (data.containsKey('decoration_id')) {
      context.handle(
        _decorationIdMeta,
        decorationId.isAcceptableOrUnknown(
          data['decoration_id']!,
          _decorationIdMeta,
        ),
      );
    } else if (isInserting) {
      context.missing(_decorationIdMeta);
    }
    if (data.containsKey('x')) {
      context.handle(_xMeta, x.isAcceptableOrUnknown(data['x']!, _xMeta));
    }
    if (data.containsKey('y')) {
      context.handle(_yMeta, y.isAcceptableOrUnknown(data['y']!, _yMeta));
    }
    return context;
  }

  @override
  Set<GeneratedColumn> get $primaryKey => {id};
  @override
  OwnedDecorationRow map(Map<String, dynamic> data, {String? tablePrefix}) {
    final effectivePrefix = tablePrefix != null ? '$tablePrefix.' : '';
    return OwnedDecorationRow(
      id: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}id'],
      )!,
      decorationId: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}decoration_id'],
      )!,
      area: $OwnedDecorationsTable.$converterarean.fromSql(
        attachedDatabase.typeMapping.read(
          DriftSqlType.string,
          data['${effectivePrefix}area'],
        ),
      ),
      x: attachedDatabase.typeMapping.read(
        DriftSqlType.int,
        data['${effectivePrefix}x'],
      ),
      y: attachedDatabase.typeMapping.read(
        DriftSqlType.int,
        data['${effectivePrefix}y'],
      ),
    );
  }

  @override
  $OwnedDecorationsTable createAlias(String alias) {
    return $OwnedDecorationsTable(attachedDatabase, alias);
  }

  static JsonTypeConverter2<AreaId, String, String> $converterarea =
      const EnumNameConverter<AreaId>(AreaId.values);
  static JsonTypeConverter2<AreaId?, String?, String?> $converterarean =
      JsonTypeConverter2.asNullable($converterarea);
  @override
  bool get isStrict => true;
}

class OwnedDecorationRow extends DataClass
    implements Insertable<OwnedDecorationRow> {
  final String id;
  final String decorationId;

  /// These three are null while it is in storage.
  final AreaId? area;
  final int? x;
  final int? y;
  const OwnedDecorationRow({
    required this.id,
    required this.decorationId,
    this.area,
    this.x,
    this.y,
  });
  @override
  Map<String, Expression> toColumns(bool nullToAbsent) {
    final map = <String, Expression>{};
    map['id'] = Variable<String>(id);
    map['decoration_id'] = Variable<String>(decorationId);
    if (!nullToAbsent || area != null) {
      map['area'] = Variable<String>(
        $OwnedDecorationsTable.$converterarean.toSql(area),
      );
    }
    if (!nullToAbsent || x != null) {
      map['x'] = Variable<int>(x);
    }
    if (!nullToAbsent || y != null) {
      map['y'] = Variable<int>(y);
    }
    return map;
  }

  OwnedDecorationsCompanion toCompanion(bool nullToAbsent) {
    return OwnedDecorationsCompanion(
      id: Value(id),
      decorationId: Value(decorationId),
      area: area == null && nullToAbsent ? const Value.absent() : Value(area),
      x: x == null && nullToAbsent ? const Value.absent() : Value(x),
      y: y == null && nullToAbsent ? const Value.absent() : Value(y),
    );
  }

  factory OwnedDecorationRow.fromJson(
    Map<String, dynamic> json, {
    ValueSerializer? serializer,
  }) {
    serializer ??= driftRuntimeOptions.defaultSerializer;
    return OwnedDecorationRow(
      id: serializer.fromJson<String>(json['id']),
      decorationId: serializer.fromJson<String>(json['decorationId']),
      area: $OwnedDecorationsTable.$converterarean.fromJson(
        serializer.fromJson<String?>(json['area']),
      ),
      x: serializer.fromJson<int?>(json['x']),
      y: serializer.fromJson<int?>(json['y']),
    );
  }
  @override
  Map<String, dynamic> toJson({ValueSerializer? serializer}) {
    serializer ??= driftRuntimeOptions.defaultSerializer;
    return <String, dynamic>{
      'id': serializer.toJson<String>(id),
      'decorationId': serializer.toJson<String>(decorationId),
      'area': serializer.toJson<String?>(
        $OwnedDecorationsTable.$converterarean.toJson(area),
      ),
      'x': serializer.toJson<int?>(x),
      'y': serializer.toJson<int?>(y),
    };
  }

  OwnedDecorationRow copyWith({
    String? id,
    String? decorationId,
    Value<AreaId?> area = const Value.absent(),
    Value<int?> x = const Value.absent(),
    Value<int?> y = const Value.absent(),
  }) => OwnedDecorationRow(
    id: id ?? this.id,
    decorationId: decorationId ?? this.decorationId,
    area: area.present ? area.value : this.area,
    x: x.present ? x.value : this.x,
    y: y.present ? y.value : this.y,
  );
  OwnedDecorationRow copyWithCompanion(OwnedDecorationsCompanion data) {
    return OwnedDecorationRow(
      id: data.id.present ? data.id.value : this.id,
      decorationId: data.decorationId.present
          ? data.decorationId.value
          : this.decorationId,
      area: data.area.present ? data.area.value : this.area,
      x: data.x.present ? data.x.value : this.x,
      y: data.y.present ? data.y.value : this.y,
    );
  }

  @override
  String toString() {
    return (StringBuffer('OwnedDecorationRow(')
          ..write('id: $id, ')
          ..write('decorationId: $decorationId, ')
          ..write('area: $area, ')
          ..write('x: $x, ')
          ..write('y: $y')
          ..write(')'))
        .toString();
  }

  @override
  int get hashCode => Object.hash(id, decorationId, area, x, y);
  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      (other is OwnedDecorationRow &&
          other.id == this.id &&
          other.decorationId == this.decorationId &&
          other.area == this.area &&
          other.x == this.x &&
          other.y == this.y);
}

class OwnedDecorationsCompanion extends UpdateCompanion<OwnedDecorationRow> {
  final Value<String> id;
  final Value<String> decorationId;
  final Value<AreaId?> area;
  final Value<int?> x;
  final Value<int?> y;
  final Value<int> rowid;
  const OwnedDecorationsCompanion({
    this.id = const Value.absent(),
    this.decorationId = const Value.absent(),
    this.area = const Value.absent(),
    this.x = const Value.absent(),
    this.y = const Value.absent(),
    this.rowid = const Value.absent(),
  });
  OwnedDecorationsCompanion.insert({
    required String id,
    required String decorationId,
    this.area = const Value.absent(),
    this.x = const Value.absent(),
    this.y = const Value.absent(),
    this.rowid = const Value.absent(),
  }) : id = Value(id),
       decorationId = Value(decorationId);
  static Insertable<OwnedDecorationRow> custom({
    Expression<String>? id,
    Expression<String>? decorationId,
    Expression<String>? area,
    Expression<int>? x,
    Expression<int>? y,
    Expression<int>? rowid,
  }) {
    return RawValuesInsertable({
      if (id != null) 'id': id,
      if (decorationId != null) 'decoration_id': decorationId,
      if (area != null) 'area': area,
      if (x != null) 'x': x,
      if (y != null) 'y': y,
      if (rowid != null) 'rowid': rowid,
    });
  }

  OwnedDecorationsCompanion copyWith({
    Value<String>? id,
    Value<String>? decorationId,
    Value<AreaId?>? area,
    Value<int?>? x,
    Value<int?>? y,
    Value<int>? rowid,
  }) {
    return OwnedDecorationsCompanion(
      id: id ?? this.id,
      decorationId: decorationId ?? this.decorationId,
      area: area ?? this.area,
      x: x ?? this.x,
      y: y ?? this.y,
      rowid: rowid ?? this.rowid,
    );
  }

  @override
  Map<String, Expression> toColumns(bool nullToAbsent) {
    final map = <String, Expression>{};
    if (id.present) {
      map['id'] = Variable<String>(id.value);
    }
    if (decorationId.present) {
      map['decoration_id'] = Variable<String>(decorationId.value);
    }
    if (area.present) {
      map['area'] = Variable<String>(
        $OwnedDecorationsTable.$converterarean.toSql(area.value),
      );
    }
    if (x.present) {
      map['x'] = Variable<int>(x.value);
    }
    if (y.present) {
      map['y'] = Variable<int>(y.value);
    }
    if (rowid.present) {
      map['rowid'] = Variable<int>(rowid.value);
    }
    return map;
  }

  @override
  String toString() {
    return (StringBuffer('OwnedDecorationsCompanion(')
          ..write('id: $id, ')
          ..write('decorationId: $decorationId, ')
          ..write('area: $area, ')
          ..write('x: $x, ')
          ..write('y: $y, ')
          ..write('rowid: $rowid')
          ..write(')'))
        .toString();
  }
}

class $CoinEntriesTable extends CoinEntries
    with TableInfo<$CoinEntriesTable, CoinEntryRow> {
  @override
  final GeneratedDatabase attachedDatabase;
  final String? _alias;
  $CoinEntriesTable(this.attachedDatabase, [this._alias]);
  static const VerificationMeta _idMeta = const VerificationMeta('id');
  @override
  late final GeneratedColumn<String> id = GeneratedColumn<String>(
    'id',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _amountMeta = const VerificationMeta('amount');
  @override
  late final GeneratedColumn<int> amount = GeneratedColumn<int>(
    'amount',
    aliasedName,
    false,
    type: DriftSqlType.int,
    requiredDuringInsert: true,
  );
  @override
  late final GeneratedColumnWithTypeConverter<CoinReason, String> reason =
      GeneratedColumn<String>(
        'reason',
        aliasedName,
        false,
        type: DriftSqlType.string,
        requiredDuringInsert: true,
      ).withConverter<CoinReason>($CoinEntriesTable.$converterreason);
  @override
  late final GeneratedColumnWithTypeConverter<DateTime, int> at =
      GeneratedColumn<int>(
        'at',
        aliasedName,
        false,
        type: DriftSqlType.int,
        requiredDuringInsert: true,
      ).withConverter<DateTime>($CoinEntriesTable.$converterat);
  @override
  List<GeneratedColumn> get $columns => [id, amount, reason, at];
  @override
  String get aliasedName => _alias ?? actualTableName;
  @override
  String get actualTableName => $name;
  static const String $name = 'coin_entries';
  @override
  VerificationContext validateIntegrity(
    Insertable<CoinEntryRow> instance, {
    bool isInserting = false,
  }) {
    final context = VerificationContext();
    final data = instance.toColumns(true);
    if (data.containsKey('id')) {
      context.handle(_idMeta, id.isAcceptableOrUnknown(data['id']!, _idMeta));
    } else if (isInserting) {
      context.missing(_idMeta);
    }
    if (data.containsKey('amount')) {
      context.handle(
        _amountMeta,
        amount.isAcceptableOrUnknown(data['amount']!, _amountMeta),
      );
    } else if (isInserting) {
      context.missing(_amountMeta);
    }
    return context;
  }

  @override
  Set<GeneratedColumn> get $primaryKey => {id};
  @override
  CoinEntryRow map(Map<String, dynamic> data, {String? tablePrefix}) {
    final effectivePrefix = tablePrefix != null ? '$tablePrefix.' : '';
    return CoinEntryRow(
      id: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}id'],
      )!,
      amount: attachedDatabase.typeMapping.read(
        DriftSqlType.int,
        data['${effectivePrefix}amount'],
      )!,
      reason: $CoinEntriesTable.$converterreason.fromSql(
        attachedDatabase.typeMapping.read(
          DriftSqlType.string,
          data['${effectivePrefix}reason'],
        )!,
      ),
      at: $CoinEntriesTable.$converterat.fromSql(
        attachedDatabase.typeMapping.read(
          DriftSqlType.int,
          data['${effectivePrefix}at'],
        )!,
      ),
    );
  }

  @override
  $CoinEntriesTable createAlias(String alias) {
    return $CoinEntriesTable(attachedDatabase, alias);
  }

  static JsonTypeConverter2<CoinReason, String, String> $converterreason =
      const EnumNameConverter<CoinReason>(CoinReason.values);
  static TypeConverter<DateTime, int> $converterat = const UtcConverter();
  @override
  bool get isStrict => true;
}

class CoinEntryRow extends DataClass implements Insertable<CoinEntryRow> {
  final String id;
  final int amount;
  final CoinReason reason;
  final DateTime at;
  const CoinEntryRow({
    required this.id,
    required this.amount,
    required this.reason,
    required this.at,
  });
  @override
  Map<String, Expression> toColumns(bool nullToAbsent) {
    final map = <String, Expression>{};
    map['id'] = Variable<String>(id);
    map['amount'] = Variable<int>(amount);
    {
      map['reason'] = Variable<String>(
        $CoinEntriesTable.$converterreason.toSql(reason),
      );
    }
    {
      map['at'] = Variable<int>($CoinEntriesTable.$converterat.toSql(at));
    }
    return map;
  }

  CoinEntriesCompanion toCompanion(bool nullToAbsent) {
    return CoinEntriesCompanion(
      id: Value(id),
      amount: Value(amount),
      reason: Value(reason),
      at: Value(at),
    );
  }

  factory CoinEntryRow.fromJson(
    Map<String, dynamic> json, {
    ValueSerializer? serializer,
  }) {
    serializer ??= driftRuntimeOptions.defaultSerializer;
    return CoinEntryRow(
      id: serializer.fromJson<String>(json['id']),
      amount: serializer.fromJson<int>(json['amount']),
      reason: $CoinEntriesTable.$converterreason.fromJson(
        serializer.fromJson<String>(json['reason']),
      ),
      at: serializer.fromJson<DateTime>(json['at']),
    );
  }
  @override
  Map<String, dynamic> toJson({ValueSerializer? serializer}) {
    serializer ??= driftRuntimeOptions.defaultSerializer;
    return <String, dynamic>{
      'id': serializer.toJson<String>(id),
      'amount': serializer.toJson<int>(amount),
      'reason': serializer.toJson<String>(
        $CoinEntriesTable.$converterreason.toJson(reason),
      ),
      'at': serializer.toJson<DateTime>(at),
    };
  }

  CoinEntryRow copyWith({
    String? id,
    int? amount,
    CoinReason? reason,
    DateTime? at,
  }) => CoinEntryRow(
    id: id ?? this.id,
    amount: amount ?? this.amount,
    reason: reason ?? this.reason,
    at: at ?? this.at,
  );
  CoinEntryRow copyWithCompanion(CoinEntriesCompanion data) {
    return CoinEntryRow(
      id: data.id.present ? data.id.value : this.id,
      amount: data.amount.present ? data.amount.value : this.amount,
      reason: data.reason.present ? data.reason.value : this.reason,
      at: data.at.present ? data.at.value : this.at,
    );
  }

  @override
  String toString() {
    return (StringBuffer('CoinEntryRow(')
          ..write('id: $id, ')
          ..write('amount: $amount, ')
          ..write('reason: $reason, ')
          ..write('at: $at')
          ..write(')'))
        .toString();
  }

  @override
  int get hashCode => Object.hash(id, amount, reason, at);
  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      (other is CoinEntryRow &&
          other.id == this.id &&
          other.amount == this.amount &&
          other.reason == this.reason &&
          other.at == this.at);
}

class CoinEntriesCompanion extends UpdateCompanion<CoinEntryRow> {
  final Value<String> id;
  final Value<int> amount;
  final Value<CoinReason> reason;
  final Value<DateTime> at;
  final Value<int> rowid;
  const CoinEntriesCompanion({
    this.id = const Value.absent(),
    this.amount = const Value.absent(),
    this.reason = const Value.absent(),
    this.at = const Value.absent(),
    this.rowid = const Value.absent(),
  });
  CoinEntriesCompanion.insert({
    required String id,
    required int amount,
    required CoinReason reason,
    required DateTime at,
    this.rowid = const Value.absent(),
  }) : id = Value(id),
       amount = Value(amount),
       reason = Value(reason),
       at = Value(at);
  static Insertable<CoinEntryRow> custom({
    Expression<String>? id,
    Expression<int>? amount,
    Expression<String>? reason,
    Expression<int>? at,
    Expression<int>? rowid,
  }) {
    return RawValuesInsertable({
      if (id != null) 'id': id,
      if (amount != null) 'amount': amount,
      if (reason != null) 'reason': reason,
      if (at != null) 'at': at,
      if (rowid != null) 'rowid': rowid,
    });
  }

  CoinEntriesCompanion copyWith({
    Value<String>? id,
    Value<int>? amount,
    Value<CoinReason>? reason,
    Value<DateTime>? at,
    Value<int>? rowid,
  }) {
    return CoinEntriesCompanion(
      id: id ?? this.id,
      amount: amount ?? this.amount,
      reason: reason ?? this.reason,
      at: at ?? this.at,
      rowid: rowid ?? this.rowid,
    );
  }

  @override
  Map<String, Expression> toColumns(bool nullToAbsent) {
    final map = <String, Expression>{};
    if (id.present) {
      map['id'] = Variable<String>(id.value);
    }
    if (amount.present) {
      map['amount'] = Variable<int>(amount.value);
    }
    if (reason.present) {
      map['reason'] = Variable<String>(
        $CoinEntriesTable.$converterreason.toSql(reason.value),
      );
    }
    if (at.present) {
      map['at'] = Variable<int>($CoinEntriesTable.$converterat.toSql(at.value));
    }
    if (rowid.present) {
      map['rowid'] = Variable<int>(rowid.value);
    }
    return map;
  }

  @override
  String toString() {
    return (StringBuffer('CoinEntriesCompanion(')
          ..write('id: $id, ')
          ..write('amount: $amount, ')
          ..write('reason: $reason, ')
          ..write('at: $at, ')
          ..write('rowid: $rowid')
          ..write(')'))
        .toString();
  }
}

class $StreaksTable extends Streaks with TableInfo<$StreaksTable, StreakRow> {
  @override
  final GeneratedDatabase attachedDatabase;
  final String? _alias;
  $StreaksTable(this.attachedDatabase, [this._alias]);
  static const VerificationMeta _idMeta = const VerificationMeta('id');
  @override
  late final GeneratedColumn<int> id = GeneratedColumn<int>(
    'id',
    aliasedName,
    false,
    type: DriftSqlType.int,
    requiredDuringInsert: false,
  );
  static const VerificationMeta _currentMeta = const VerificationMeta(
    'current',
  );
  @override
  late final GeneratedColumn<int> current = GeneratedColumn<int>(
    'current',
    aliasedName,
    false,
    type: DriftSqlType.int,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _bestMeta = const VerificationMeta('best');
  @override
  late final GeneratedColumn<int> best = GeneratedColumn<int>(
    'best',
    aliasedName,
    false,
    type: DriftSqlType.int,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _candlesMeta = const VerificationMeta(
    'candles',
  );
  @override
  late final GeneratedColumn<int> candles = GeneratedColumn<int>(
    'candles',
    aliasedName,
    false,
    type: DriftSqlType.int,
    requiredDuringInsert: true,
  );
  @override
  late final GeneratedColumnWithTypeConverter<LocalDate?, String> lastDate =
      GeneratedColumn<String>(
        'last_date',
        aliasedName,
        true,
        type: DriftSqlType.string,
        requiredDuringInsert: false,
      ).withConverter<LocalDate?>($StreaksTable.$converterlastDaten);
  @override
  late final GeneratedColumnWithTypeConverter<DateTime?, int> lastBedtime =
      GeneratedColumn<int>(
        'last_bedtime',
        aliasedName,
        true,
        type: DriftSqlType.int,
        requiredDuringInsert: false,
      ).withConverter<DateTime?>($StreaksTable.$converterlastBedtimen);
  @override
  late final GeneratedColumnWithTypeConverter<DateTime?, int> lastWakeTime =
      GeneratedColumn<int>(
        'last_wake_time',
        aliasedName,
        true,
        type: DriftSqlType.int,
        requiredDuringInsert: false,
      ).withConverter<DateTime?>($StreaksTable.$converterlastWakeTimen);
  @override
  late final GeneratedColumnWithTypeConverter<Duration?, int>
  lastBedtimeOffset = GeneratedColumn<int>(
    'last_bedtime_offset',
    aliasedName,
    true,
    type: DriftSqlType.int,
    requiredDuringInsert: false,
  ).withConverter<Duration?>($StreaksTable.$converterlastBedtimeOffsetn);
  @override
  late final GeneratedColumnWithTypeConverter<Duration?, int> lastWakeOffset =
      GeneratedColumn<int>(
        'last_wake_offset',
        aliasedName,
        true,
        type: DriftSqlType.int,
        requiredDuringInsert: false,
      ).withConverter<Duration?>($StreaksTable.$converterlastWakeOffsetn);
  @override
  List<GeneratedColumn> get $columns => [
    id,
    current,
    best,
    candles,
    lastDate,
    lastBedtime,
    lastWakeTime,
    lastBedtimeOffset,
    lastWakeOffset,
  ];
  @override
  String get aliasedName => _alias ?? actualTableName;
  @override
  String get actualTableName => $name;
  static const String $name = 'streaks';
  @override
  VerificationContext validateIntegrity(
    Insertable<StreakRow> instance, {
    bool isInserting = false,
  }) {
    final context = VerificationContext();
    final data = instance.toColumns(true);
    if (data.containsKey('id')) {
      context.handle(_idMeta, id.isAcceptableOrUnknown(data['id']!, _idMeta));
    }
    if (data.containsKey('current')) {
      context.handle(
        _currentMeta,
        current.isAcceptableOrUnknown(data['current']!, _currentMeta),
      );
    } else if (isInserting) {
      context.missing(_currentMeta);
    }
    if (data.containsKey('best')) {
      context.handle(
        _bestMeta,
        best.isAcceptableOrUnknown(data['best']!, _bestMeta),
      );
    } else if (isInserting) {
      context.missing(_bestMeta);
    }
    if (data.containsKey('candles')) {
      context.handle(
        _candlesMeta,
        candles.isAcceptableOrUnknown(data['candles']!, _candlesMeta),
      );
    } else if (isInserting) {
      context.missing(_candlesMeta);
    }
    return context;
  }

  @override
  Set<GeneratedColumn> get $primaryKey => {id};
  @override
  StreakRow map(Map<String, dynamic> data, {String? tablePrefix}) {
    final effectivePrefix = tablePrefix != null ? '$tablePrefix.' : '';
    return StreakRow(
      id: attachedDatabase.typeMapping.read(
        DriftSqlType.int,
        data['${effectivePrefix}id'],
      )!,
      current: attachedDatabase.typeMapping.read(
        DriftSqlType.int,
        data['${effectivePrefix}current'],
      )!,
      best: attachedDatabase.typeMapping.read(
        DriftSqlType.int,
        data['${effectivePrefix}best'],
      )!,
      candles: attachedDatabase.typeMapping.read(
        DriftSqlType.int,
        data['${effectivePrefix}candles'],
      )!,
      lastDate: $StreaksTable.$converterlastDaten.fromSql(
        attachedDatabase.typeMapping.read(
          DriftSqlType.string,
          data['${effectivePrefix}last_date'],
        ),
      ),
      lastBedtime: $StreaksTable.$converterlastBedtimen.fromSql(
        attachedDatabase.typeMapping.read(
          DriftSqlType.int,
          data['${effectivePrefix}last_bedtime'],
        ),
      ),
      lastWakeTime: $StreaksTable.$converterlastWakeTimen.fromSql(
        attachedDatabase.typeMapping.read(
          DriftSqlType.int,
          data['${effectivePrefix}last_wake_time'],
        ),
      ),
      lastBedtimeOffset: $StreaksTable.$converterlastBedtimeOffsetn.fromSql(
        attachedDatabase.typeMapping.read(
          DriftSqlType.int,
          data['${effectivePrefix}last_bedtime_offset'],
        ),
      ),
      lastWakeOffset: $StreaksTable.$converterlastWakeOffsetn.fromSql(
        attachedDatabase.typeMapping.read(
          DriftSqlType.int,
          data['${effectivePrefix}last_wake_offset'],
        ),
      ),
    );
  }

  @override
  $StreaksTable createAlias(String alias) {
    return $StreaksTable(attachedDatabase, alias);
  }

  static TypeConverter<LocalDate, String> $converterlastDate =
      const LocalDateConverter();
  static TypeConverter<LocalDate?, String?> $converterlastDaten =
      NullAwareTypeConverter.wrap($converterlastDate);
  static TypeConverter<DateTime, int> $converterlastBedtime =
      const UtcConverter();
  static TypeConverter<DateTime?, int?> $converterlastBedtimen =
      NullAwareTypeConverter.wrap($converterlastBedtime);
  static TypeConverter<DateTime, int> $converterlastWakeTime =
      const UtcConverter();
  static TypeConverter<DateTime?, int?> $converterlastWakeTimen =
      NullAwareTypeConverter.wrap($converterlastWakeTime);
  static TypeConverter<Duration, int> $converterlastBedtimeOffset =
      const DurationConverter();
  static TypeConverter<Duration?, int?> $converterlastBedtimeOffsetn =
      NullAwareTypeConverter.wrap($converterlastBedtimeOffset);
  static TypeConverter<Duration, int> $converterlastWakeOffset =
      const DurationConverter();
  static TypeConverter<Duration?, int?> $converterlastWakeOffsetn =
      NullAwareTypeConverter.wrap($converterlastWakeOffset);
  @override
  bool get isStrict => true;
}

class StreakRow extends DataClass implements Insertable<StreakRow> {
  final int id;
  final int current;
  final int best;
  final int candles;

  /// The last night that was counted. A copy, because that night may have been
  /// skipped without the inn ever opening.
  final LocalDate? lastDate;
  final DateTime? lastBedtime;
  final DateTime? lastWakeTime;
  final Duration? lastBedtimeOffset;
  final Duration? lastWakeOffset;
  const StreakRow({
    required this.id,
    required this.current,
    required this.best,
    required this.candles,
    this.lastDate,
    this.lastBedtime,
    this.lastWakeTime,
    this.lastBedtimeOffset,
    this.lastWakeOffset,
  });
  @override
  Map<String, Expression> toColumns(bool nullToAbsent) {
    final map = <String, Expression>{};
    map['id'] = Variable<int>(id);
    map['current'] = Variable<int>(current);
    map['best'] = Variable<int>(best);
    map['candles'] = Variable<int>(candles);
    if (!nullToAbsent || lastDate != null) {
      map['last_date'] = Variable<String>(
        $StreaksTable.$converterlastDaten.toSql(lastDate),
      );
    }
    if (!nullToAbsent || lastBedtime != null) {
      map['last_bedtime'] = Variable<int>(
        $StreaksTable.$converterlastBedtimen.toSql(lastBedtime),
      );
    }
    if (!nullToAbsent || lastWakeTime != null) {
      map['last_wake_time'] = Variable<int>(
        $StreaksTable.$converterlastWakeTimen.toSql(lastWakeTime),
      );
    }
    if (!nullToAbsent || lastBedtimeOffset != null) {
      map['last_bedtime_offset'] = Variable<int>(
        $StreaksTable.$converterlastBedtimeOffsetn.toSql(lastBedtimeOffset),
      );
    }
    if (!nullToAbsent || lastWakeOffset != null) {
      map['last_wake_offset'] = Variable<int>(
        $StreaksTable.$converterlastWakeOffsetn.toSql(lastWakeOffset),
      );
    }
    return map;
  }

  StreaksCompanion toCompanion(bool nullToAbsent) {
    return StreaksCompanion(
      id: Value(id),
      current: Value(current),
      best: Value(best),
      candles: Value(candles),
      lastDate: lastDate == null && nullToAbsent
          ? const Value.absent()
          : Value(lastDate),
      lastBedtime: lastBedtime == null && nullToAbsent
          ? const Value.absent()
          : Value(lastBedtime),
      lastWakeTime: lastWakeTime == null && nullToAbsent
          ? const Value.absent()
          : Value(lastWakeTime),
      lastBedtimeOffset: lastBedtimeOffset == null && nullToAbsent
          ? const Value.absent()
          : Value(lastBedtimeOffset),
      lastWakeOffset: lastWakeOffset == null && nullToAbsent
          ? const Value.absent()
          : Value(lastWakeOffset),
    );
  }

  factory StreakRow.fromJson(
    Map<String, dynamic> json, {
    ValueSerializer? serializer,
  }) {
    serializer ??= driftRuntimeOptions.defaultSerializer;
    return StreakRow(
      id: serializer.fromJson<int>(json['id']),
      current: serializer.fromJson<int>(json['current']),
      best: serializer.fromJson<int>(json['best']),
      candles: serializer.fromJson<int>(json['candles']),
      lastDate: serializer.fromJson<LocalDate?>(json['lastDate']),
      lastBedtime: serializer.fromJson<DateTime?>(json['lastBedtime']),
      lastWakeTime: serializer.fromJson<DateTime?>(json['lastWakeTime']),
      lastBedtimeOffset: serializer.fromJson<Duration?>(
        json['lastBedtimeOffset'],
      ),
      lastWakeOffset: serializer.fromJson<Duration?>(json['lastWakeOffset']),
    );
  }
  @override
  Map<String, dynamic> toJson({ValueSerializer? serializer}) {
    serializer ??= driftRuntimeOptions.defaultSerializer;
    return <String, dynamic>{
      'id': serializer.toJson<int>(id),
      'current': serializer.toJson<int>(current),
      'best': serializer.toJson<int>(best),
      'candles': serializer.toJson<int>(candles),
      'lastDate': serializer.toJson<LocalDate?>(lastDate),
      'lastBedtime': serializer.toJson<DateTime?>(lastBedtime),
      'lastWakeTime': serializer.toJson<DateTime?>(lastWakeTime),
      'lastBedtimeOffset': serializer.toJson<Duration?>(lastBedtimeOffset),
      'lastWakeOffset': serializer.toJson<Duration?>(lastWakeOffset),
    };
  }

  StreakRow copyWith({
    int? id,
    int? current,
    int? best,
    int? candles,
    Value<LocalDate?> lastDate = const Value.absent(),
    Value<DateTime?> lastBedtime = const Value.absent(),
    Value<DateTime?> lastWakeTime = const Value.absent(),
    Value<Duration?> lastBedtimeOffset = const Value.absent(),
    Value<Duration?> lastWakeOffset = const Value.absent(),
  }) => StreakRow(
    id: id ?? this.id,
    current: current ?? this.current,
    best: best ?? this.best,
    candles: candles ?? this.candles,
    lastDate: lastDate.present ? lastDate.value : this.lastDate,
    lastBedtime: lastBedtime.present ? lastBedtime.value : this.lastBedtime,
    lastWakeTime: lastWakeTime.present ? lastWakeTime.value : this.lastWakeTime,
    lastBedtimeOffset: lastBedtimeOffset.present
        ? lastBedtimeOffset.value
        : this.lastBedtimeOffset,
    lastWakeOffset: lastWakeOffset.present
        ? lastWakeOffset.value
        : this.lastWakeOffset,
  );
  StreakRow copyWithCompanion(StreaksCompanion data) {
    return StreakRow(
      id: data.id.present ? data.id.value : this.id,
      current: data.current.present ? data.current.value : this.current,
      best: data.best.present ? data.best.value : this.best,
      candles: data.candles.present ? data.candles.value : this.candles,
      lastDate: data.lastDate.present ? data.lastDate.value : this.lastDate,
      lastBedtime: data.lastBedtime.present
          ? data.lastBedtime.value
          : this.lastBedtime,
      lastWakeTime: data.lastWakeTime.present
          ? data.lastWakeTime.value
          : this.lastWakeTime,
      lastBedtimeOffset: data.lastBedtimeOffset.present
          ? data.lastBedtimeOffset.value
          : this.lastBedtimeOffset,
      lastWakeOffset: data.lastWakeOffset.present
          ? data.lastWakeOffset.value
          : this.lastWakeOffset,
    );
  }

  @override
  String toString() {
    return (StringBuffer('StreakRow(')
          ..write('id: $id, ')
          ..write('current: $current, ')
          ..write('best: $best, ')
          ..write('candles: $candles, ')
          ..write('lastDate: $lastDate, ')
          ..write('lastBedtime: $lastBedtime, ')
          ..write('lastWakeTime: $lastWakeTime, ')
          ..write('lastBedtimeOffset: $lastBedtimeOffset, ')
          ..write('lastWakeOffset: $lastWakeOffset')
          ..write(')'))
        .toString();
  }

  @override
  int get hashCode => Object.hash(
    id,
    current,
    best,
    candles,
    lastDate,
    lastBedtime,
    lastWakeTime,
    lastBedtimeOffset,
    lastWakeOffset,
  );
  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      (other is StreakRow &&
          other.id == this.id &&
          other.current == this.current &&
          other.best == this.best &&
          other.candles == this.candles &&
          other.lastDate == this.lastDate &&
          other.lastBedtime == this.lastBedtime &&
          other.lastWakeTime == this.lastWakeTime &&
          other.lastBedtimeOffset == this.lastBedtimeOffset &&
          other.lastWakeOffset == this.lastWakeOffset);
}

class StreaksCompanion extends UpdateCompanion<StreakRow> {
  final Value<int> id;
  final Value<int> current;
  final Value<int> best;
  final Value<int> candles;
  final Value<LocalDate?> lastDate;
  final Value<DateTime?> lastBedtime;
  final Value<DateTime?> lastWakeTime;
  final Value<Duration?> lastBedtimeOffset;
  final Value<Duration?> lastWakeOffset;
  const StreaksCompanion({
    this.id = const Value.absent(),
    this.current = const Value.absent(),
    this.best = const Value.absent(),
    this.candles = const Value.absent(),
    this.lastDate = const Value.absent(),
    this.lastBedtime = const Value.absent(),
    this.lastWakeTime = const Value.absent(),
    this.lastBedtimeOffset = const Value.absent(),
    this.lastWakeOffset = const Value.absent(),
  });
  StreaksCompanion.insert({
    this.id = const Value.absent(),
    required int current,
    required int best,
    required int candles,
    this.lastDate = const Value.absent(),
    this.lastBedtime = const Value.absent(),
    this.lastWakeTime = const Value.absent(),
    this.lastBedtimeOffset = const Value.absent(),
    this.lastWakeOffset = const Value.absent(),
  }) : current = Value(current),
       best = Value(best),
       candles = Value(candles);
  static Insertable<StreakRow> custom({
    Expression<int>? id,
    Expression<int>? current,
    Expression<int>? best,
    Expression<int>? candles,
    Expression<String>? lastDate,
    Expression<int>? lastBedtime,
    Expression<int>? lastWakeTime,
    Expression<int>? lastBedtimeOffset,
    Expression<int>? lastWakeOffset,
  }) {
    return RawValuesInsertable({
      if (id != null) 'id': id,
      if (current != null) 'current': current,
      if (best != null) 'best': best,
      if (candles != null) 'candles': candles,
      if (lastDate != null) 'last_date': lastDate,
      if (lastBedtime != null) 'last_bedtime': lastBedtime,
      if (lastWakeTime != null) 'last_wake_time': lastWakeTime,
      if (lastBedtimeOffset != null) 'last_bedtime_offset': lastBedtimeOffset,
      if (lastWakeOffset != null) 'last_wake_offset': lastWakeOffset,
    });
  }

  StreaksCompanion copyWith({
    Value<int>? id,
    Value<int>? current,
    Value<int>? best,
    Value<int>? candles,
    Value<LocalDate?>? lastDate,
    Value<DateTime?>? lastBedtime,
    Value<DateTime?>? lastWakeTime,
    Value<Duration?>? lastBedtimeOffset,
    Value<Duration?>? lastWakeOffset,
  }) {
    return StreaksCompanion(
      id: id ?? this.id,
      current: current ?? this.current,
      best: best ?? this.best,
      candles: candles ?? this.candles,
      lastDate: lastDate ?? this.lastDate,
      lastBedtime: lastBedtime ?? this.lastBedtime,
      lastWakeTime: lastWakeTime ?? this.lastWakeTime,
      lastBedtimeOffset: lastBedtimeOffset ?? this.lastBedtimeOffset,
      lastWakeOffset: lastWakeOffset ?? this.lastWakeOffset,
    );
  }

  @override
  Map<String, Expression> toColumns(bool nullToAbsent) {
    final map = <String, Expression>{};
    if (id.present) {
      map['id'] = Variable<int>(id.value);
    }
    if (current.present) {
      map['current'] = Variable<int>(current.value);
    }
    if (best.present) {
      map['best'] = Variable<int>(best.value);
    }
    if (candles.present) {
      map['candles'] = Variable<int>(candles.value);
    }
    if (lastDate.present) {
      map['last_date'] = Variable<String>(
        $StreaksTable.$converterlastDaten.toSql(lastDate.value),
      );
    }
    if (lastBedtime.present) {
      map['last_bedtime'] = Variable<int>(
        $StreaksTable.$converterlastBedtimen.toSql(lastBedtime.value),
      );
    }
    if (lastWakeTime.present) {
      map['last_wake_time'] = Variable<int>(
        $StreaksTable.$converterlastWakeTimen.toSql(lastWakeTime.value),
      );
    }
    if (lastBedtimeOffset.present) {
      map['last_bedtime_offset'] = Variable<int>(
        $StreaksTable.$converterlastBedtimeOffsetn.toSql(
          lastBedtimeOffset.value,
        ),
      );
    }
    if (lastWakeOffset.present) {
      map['last_wake_offset'] = Variable<int>(
        $StreaksTable.$converterlastWakeOffsetn.toSql(lastWakeOffset.value),
      );
    }
    return map;
  }

  @override
  String toString() {
    return (StringBuffer('StreaksCompanion(')
          ..write('id: $id, ')
          ..write('current: $current, ')
          ..write('best: $best, ')
          ..write('candles: $candles, ')
          ..write('lastDate: $lastDate, ')
          ..write('lastBedtime: $lastBedtime, ')
          ..write('lastWakeTime: $lastWakeTime, ')
          ..write('lastBedtimeOffset: $lastBedtimeOffset, ')
          ..write('lastWakeOffset: $lastWakeOffset')
          ..write(')'))
        .toString();
  }
}

class $GuestEntriesTable extends GuestEntries
    with TableInfo<$GuestEntriesTable, GuestEntryRow> {
  @override
  final GeneratedDatabase attachedDatabase;
  final String? _alias;
  $GuestEntriesTable(this.attachedDatabase, [this._alias]);
  static const VerificationMeta _guestIdMeta = const VerificationMeta(
    'guestId',
  );
  @override
  late final GeneratedColumn<String> guestId = GeneratedColumn<String>(
    'guest_id',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: true,
  );
  @override
  late final GeneratedColumnWithTypeConverter<LocalDate, String> firstVisit =
      GeneratedColumn<String>(
        'first_visit',
        aliasedName,
        false,
        type: DriftSqlType.string,
        requiredDuringInsert: true,
      ).withConverter<LocalDate>($GuestEntriesTable.$converterfirstVisit);
  @override
  late final GeneratedColumnWithTypeConverter<LocalDate, String> lastVisit =
      GeneratedColumn<String>(
        'last_visit',
        aliasedName,
        false,
        type: DriftSqlType.string,
        requiredDuringInsert: true,
      ).withConverter<LocalDate>($GuestEntriesTable.$converterlastVisit);
  static const VerificationMeta _visitsMeta = const VerificationMeta('visits');
  @override
  late final GeneratedColumn<int> visits = GeneratedColumn<int>(
    'visits',
    aliasedName,
    false,
    type: DriftSqlType.int,
    requiredDuringInsert: true,
  );
  @override
  List<GeneratedColumn> get $columns => [
    guestId,
    firstVisit,
    lastVisit,
    visits,
  ];
  @override
  String get aliasedName => _alias ?? actualTableName;
  @override
  String get actualTableName => $name;
  static const String $name = 'guest_entries';
  @override
  VerificationContext validateIntegrity(
    Insertable<GuestEntryRow> instance, {
    bool isInserting = false,
  }) {
    final context = VerificationContext();
    final data = instance.toColumns(true);
    if (data.containsKey('guest_id')) {
      context.handle(
        _guestIdMeta,
        guestId.isAcceptableOrUnknown(data['guest_id']!, _guestIdMeta),
      );
    } else if (isInserting) {
      context.missing(_guestIdMeta);
    }
    if (data.containsKey('visits')) {
      context.handle(
        _visitsMeta,
        visits.isAcceptableOrUnknown(data['visits']!, _visitsMeta),
      );
    } else if (isInserting) {
      context.missing(_visitsMeta);
    }
    return context;
  }

  @override
  Set<GeneratedColumn> get $primaryKey => {guestId};
  @override
  GuestEntryRow map(Map<String, dynamic> data, {String? tablePrefix}) {
    final effectivePrefix = tablePrefix != null ? '$tablePrefix.' : '';
    return GuestEntryRow(
      guestId: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}guest_id'],
      )!,
      firstVisit: $GuestEntriesTable.$converterfirstVisit.fromSql(
        attachedDatabase.typeMapping.read(
          DriftSqlType.string,
          data['${effectivePrefix}first_visit'],
        )!,
      ),
      lastVisit: $GuestEntriesTable.$converterlastVisit.fromSql(
        attachedDatabase.typeMapping.read(
          DriftSqlType.string,
          data['${effectivePrefix}last_visit'],
        )!,
      ),
      visits: attachedDatabase.typeMapping.read(
        DriftSqlType.int,
        data['${effectivePrefix}visits'],
      )!,
    );
  }

  @override
  $GuestEntriesTable createAlias(String alias) {
    return $GuestEntriesTable(attachedDatabase, alias);
  }

  static TypeConverter<LocalDate, String> $converterfirstVisit =
      const LocalDateConverter();
  static TypeConverter<LocalDate, String> $converterlastVisit =
      const LocalDateConverter();
  @override
  bool get isStrict => true;
}

class GuestEntryRow extends DataClass implements Insertable<GuestEntryRow> {
  final String guestId;
  final LocalDate firstVisit;
  final LocalDate lastVisit;
  final int visits;
  const GuestEntryRow({
    required this.guestId,
    required this.firstVisit,
    required this.lastVisit,
    required this.visits,
  });
  @override
  Map<String, Expression> toColumns(bool nullToAbsent) {
    final map = <String, Expression>{};
    map['guest_id'] = Variable<String>(guestId);
    {
      map['first_visit'] = Variable<String>(
        $GuestEntriesTable.$converterfirstVisit.toSql(firstVisit),
      );
    }
    {
      map['last_visit'] = Variable<String>(
        $GuestEntriesTable.$converterlastVisit.toSql(lastVisit),
      );
    }
    map['visits'] = Variable<int>(visits);
    return map;
  }

  GuestEntriesCompanion toCompanion(bool nullToAbsent) {
    return GuestEntriesCompanion(
      guestId: Value(guestId),
      firstVisit: Value(firstVisit),
      lastVisit: Value(lastVisit),
      visits: Value(visits),
    );
  }

  factory GuestEntryRow.fromJson(
    Map<String, dynamic> json, {
    ValueSerializer? serializer,
  }) {
    serializer ??= driftRuntimeOptions.defaultSerializer;
    return GuestEntryRow(
      guestId: serializer.fromJson<String>(json['guestId']),
      firstVisit: serializer.fromJson<LocalDate>(json['firstVisit']),
      lastVisit: serializer.fromJson<LocalDate>(json['lastVisit']),
      visits: serializer.fromJson<int>(json['visits']),
    );
  }
  @override
  Map<String, dynamic> toJson({ValueSerializer? serializer}) {
    serializer ??= driftRuntimeOptions.defaultSerializer;
    return <String, dynamic>{
      'guestId': serializer.toJson<String>(guestId),
      'firstVisit': serializer.toJson<LocalDate>(firstVisit),
      'lastVisit': serializer.toJson<LocalDate>(lastVisit),
      'visits': serializer.toJson<int>(visits),
    };
  }

  GuestEntryRow copyWith({
    String? guestId,
    LocalDate? firstVisit,
    LocalDate? lastVisit,
    int? visits,
  }) => GuestEntryRow(
    guestId: guestId ?? this.guestId,
    firstVisit: firstVisit ?? this.firstVisit,
    lastVisit: lastVisit ?? this.lastVisit,
    visits: visits ?? this.visits,
  );
  GuestEntryRow copyWithCompanion(GuestEntriesCompanion data) {
    return GuestEntryRow(
      guestId: data.guestId.present ? data.guestId.value : this.guestId,
      firstVisit: data.firstVisit.present
          ? data.firstVisit.value
          : this.firstVisit,
      lastVisit: data.lastVisit.present ? data.lastVisit.value : this.lastVisit,
      visits: data.visits.present ? data.visits.value : this.visits,
    );
  }

  @override
  String toString() {
    return (StringBuffer('GuestEntryRow(')
          ..write('guestId: $guestId, ')
          ..write('firstVisit: $firstVisit, ')
          ..write('lastVisit: $lastVisit, ')
          ..write('visits: $visits')
          ..write(')'))
        .toString();
  }

  @override
  int get hashCode => Object.hash(guestId, firstVisit, lastVisit, visits);
  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      (other is GuestEntryRow &&
          other.guestId == this.guestId &&
          other.firstVisit == this.firstVisit &&
          other.lastVisit == this.lastVisit &&
          other.visits == this.visits);
}

class GuestEntriesCompanion extends UpdateCompanion<GuestEntryRow> {
  final Value<String> guestId;
  final Value<LocalDate> firstVisit;
  final Value<LocalDate> lastVisit;
  final Value<int> visits;
  final Value<int> rowid;
  const GuestEntriesCompanion({
    this.guestId = const Value.absent(),
    this.firstVisit = const Value.absent(),
    this.lastVisit = const Value.absent(),
    this.visits = const Value.absent(),
    this.rowid = const Value.absent(),
  });
  GuestEntriesCompanion.insert({
    required String guestId,
    required LocalDate firstVisit,
    required LocalDate lastVisit,
    required int visits,
    this.rowid = const Value.absent(),
  }) : guestId = Value(guestId),
       firstVisit = Value(firstVisit),
       lastVisit = Value(lastVisit),
       visits = Value(visits);
  static Insertable<GuestEntryRow> custom({
    Expression<String>? guestId,
    Expression<String>? firstVisit,
    Expression<String>? lastVisit,
    Expression<int>? visits,
    Expression<int>? rowid,
  }) {
    return RawValuesInsertable({
      if (guestId != null) 'guest_id': guestId,
      if (firstVisit != null) 'first_visit': firstVisit,
      if (lastVisit != null) 'last_visit': lastVisit,
      if (visits != null) 'visits': visits,
      if (rowid != null) 'rowid': rowid,
    });
  }

  GuestEntriesCompanion copyWith({
    Value<String>? guestId,
    Value<LocalDate>? firstVisit,
    Value<LocalDate>? lastVisit,
    Value<int>? visits,
    Value<int>? rowid,
  }) {
    return GuestEntriesCompanion(
      guestId: guestId ?? this.guestId,
      firstVisit: firstVisit ?? this.firstVisit,
      lastVisit: lastVisit ?? this.lastVisit,
      visits: visits ?? this.visits,
      rowid: rowid ?? this.rowid,
    );
  }

  @override
  Map<String, Expression> toColumns(bool nullToAbsent) {
    final map = <String, Expression>{};
    if (guestId.present) {
      map['guest_id'] = Variable<String>(guestId.value);
    }
    if (firstVisit.present) {
      map['first_visit'] = Variable<String>(
        $GuestEntriesTable.$converterfirstVisit.toSql(firstVisit.value),
      );
    }
    if (lastVisit.present) {
      map['last_visit'] = Variable<String>(
        $GuestEntriesTable.$converterlastVisit.toSql(lastVisit.value),
      );
    }
    if (visits.present) {
      map['visits'] = Variable<int>(visits.value);
    }
    if (rowid.present) {
      map['rowid'] = Variable<int>(rowid.value);
    }
    return map;
  }

  @override
  String toString() {
    return (StringBuffer('GuestEntriesCompanion(')
          ..write('guestId: $guestId, ')
          ..write('firstVisit: $firstVisit, ')
          ..write('lastVisit: $lastVisit, ')
          ..write('visits: $visits, ')
          ..write('rowid: $rowid')
          ..write(')'))
        .toString();
  }
}

class $DailyQuestsTable extends DailyQuests
    with TableInfo<$DailyQuestsTable, DailyQuestRow> {
  @override
  final GeneratedDatabase attachedDatabase;
  final String? _alias;
  $DailyQuestsTable(this.attachedDatabase, [this._alias]);
  static const VerificationMeta _idMeta = const VerificationMeta('id');
  @override
  late final GeneratedColumn<String> id = GeneratedColumn<String>(
    'id',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: true,
  );
  @override
  late final GeneratedColumnWithTypeConverter<LocalDate, String> date =
      GeneratedColumn<String>(
        'date',
        aliasedName,
        false,
        type: DriftSqlType.string,
        requiredDuringInsert: true,
      ).withConverter<LocalDate>($DailyQuestsTable.$converterdate);
  @override
  late final GeneratedColumnWithTypeConverter<QuestKind, String> kind =
      GeneratedColumn<String>(
        'kind',
        aliasedName,
        false,
        type: DriftSqlType.string,
        requiredDuringInsert: true,
      ).withConverter<QuestKind>($DailyQuestsTable.$converterkind);
  static const VerificationMeta _targetMeta = const VerificationMeta('target');
  @override
  late final GeneratedColumn<int> target = GeneratedColumn<int>(
    'target',
    aliasedName,
    false,
    type: DriftSqlType.int,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _rewardMeta = const VerificationMeta('reward');
  @override
  late final GeneratedColumn<int> reward = GeneratedColumn<int>(
    'reward',
    aliasedName,
    false,
    type: DriftSqlType.int,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _progressMeta = const VerificationMeta(
    'progress',
  );
  @override
  late final GeneratedColumn<int> progress = GeneratedColumn<int>(
    'progress',
    aliasedName,
    false,
    type: DriftSqlType.int,
    requiredDuringInsert: true,
  );
  @override
  late final GeneratedColumnWithTypeConverter<DateTime?, int> claimedAt =
      GeneratedColumn<int>(
        'claimed_at',
        aliasedName,
        true,
        type: DriftSqlType.int,
        requiredDuringInsert: false,
      ).withConverter<DateTime?>($DailyQuestsTable.$converterclaimedAtn);
  @override
  List<GeneratedColumn> get $columns => [
    id,
    date,
    kind,
    target,
    reward,
    progress,
    claimedAt,
  ];
  @override
  String get aliasedName => _alias ?? actualTableName;
  @override
  String get actualTableName => $name;
  static const String $name = 'daily_quests';
  @override
  VerificationContext validateIntegrity(
    Insertable<DailyQuestRow> instance, {
    bool isInserting = false,
  }) {
    final context = VerificationContext();
    final data = instance.toColumns(true);
    if (data.containsKey('id')) {
      context.handle(_idMeta, id.isAcceptableOrUnknown(data['id']!, _idMeta));
    } else if (isInserting) {
      context.missing(_idMeta);
    }
    if (data.containsKey('target')) {
      context.handle(
        _targetMeta,
        target.isAcceptableOrUnknown(data['target']!, _targetMeta),
      );
    } else if (isInserting) {
      context.missing(_targetMeta);
    }
    if (data.containsKey('reward')) {
      context.handle(
        _rewardMeta,
        reward.isAcceptableOrUnknown(data['reward']!, _rewardMeta),
      );
    } else if (isInserting) {
      context.missing(_rewardMeta);
    }
    if (data.containsKey('progress')) {
      context.handle(
        _progressMeta,
        progress.isAcceptableOrUnknown(data['progress']!, _progressMeta),
      );
    } else if (isInserting) {
      context.missing(_progressMeta);
    }
    return context;
  }

  @override
  Set<GeneratedColumn> get $primaryKey => {id};
  @override
  DailyQuestRow map(Map<String, dynamic> data, {String? tablePrefix}) {
    final effectivePrefix = tablePrefix != null ? '$tablePrefix.' : '';
    return DailyQuestRow(
      id: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}id'],
      )!,
      date: $DailyQuestsTable.$converterdate.fromSql(
        attachedDatabase.typeMapping.read(
          DriftSqlType.string,
          data['${effectivePrefix}date'],
        )!,
      ),
      kind: $DailyQuestsTable.$converterkind.fromSql(
        attachedDatabase.typeMapping.read(
          DriftSqlType.string,
          data['${effectivePrefix}kind'],
        )!,
      ),
      target: attachedDatabase.typeMapping.read(
        DriftSqlType.int,
        data['${effectivePrefix}target'],
      )!,
      reward: attachedDatabase.typeMapping.read(
        DriftSqlType.int,
        data['${effectivePrefix}reward'],
      )!,
      progress: attachedDatabase.typeMapping.read(
        DriftSqlType.int,
        data['${effectivePrefix}progress'],
      )!,
      claimedAt: $DailyQuestsTable.$converterclaimedAtn.fromSql(
        attachedDatabase.typeMapping.read(
          DriftSqlType.int,
          data['${effectivePrefix}claimed_at'],
        ),
      ),
    );
  }

  @override
  $DailyQuestsTable createAlias(String alias) {
    return $DailyQuestsTable(attachedDatabase, alias);
  }

  static TypeConverter<LocalDate, String> $converterdate =
      const LocalDateConverter();
  static JsonTypeConverter2<QuestKind, String, String> $converterkind =
      const EnumNameConverter<QuestKind>(QuestKind.values);
  static TypeConverter<DateTime, int> $converterclaimedAt =
      const UtcConverter();
  static TypeConverter<DateTime?, int?> $converterclaimedAtn =
      NullAwareTypeConverter.wrap($converterclaimedAt);
  @override
  bool get isStrict => true;
}

class DailyQuestRow extends DataClass implements Insertable<DailyQuestRow> {
  final String id;
  final LocalDate date;
  final QuestKind kind;
  final int target;
  final int reward;
  final int progress;
  final DateTime? claimedAt;
  const DailyQuestRow({
    required this.id,
    required this.date,
    required this.kind,
    required this.target,
    required this.reward,
    required this.progress,
    this.claimedAt,
  });
  @override
  Map<String, Expression> toColumns(bool nullToAbsent) {
    final map = <String, Expression>{};
    map['id'] = Variable<String>(id);
    {
      map['date'] = Variable<String>(
        $DailyQuestsTable.$converterdate.toSql(date),
      );
    }
    {
      map['kind'] = Variable<String>(
        $DailyQuestsTable.$converterkind.toSql(kind),
      );
    }
    map['target'] = Variable<int>(target);
    map['reward'] = Variable<int>(reward);
    map['progress'] = Variable<int>(progress);
    if (!nullToAbsent || claimedAt != null) {
      map['claimed_at'] = Variable<int>(
        $DailyQuestsTable.$converterclaimedAtn.toSql(claimedAt),
      );
    }
    return map;
  }

  DailyQuestsCompanion toCompanion(bool nullToAbsent) {
    return DailyQuestsCompanion(
      id: Value(id),
      date: Value(date),
      kind: Value(kind),
      target: Value(target),
      reward: Value(reward),
      progress: Value(progress),
      claimedAt: claimedAt == null && nullToAbsent
          ? const Value.absent()
          : Value(claimedAt),
    );
  }

  factory DailyQuestRow.fromJson(
    Map<String, dynamic> json, {
    ValueSerializer? serializer,
  }) {
    serializer ??= driftRuntimeOptions.defaultSerializer;
    return DailyQuestRow(
      id: serializer.fromJson<String>(json['id']),
      date: serializer.fromJson<LocalDate>(json['date']),
      kind: $DailyQuestsTable.$converterkind.fromJson(
        serializer.fromJson<String>(json['kind']),
      ),
      target: serializer.fromJson<int>(json['target']),
      reward: serializer.fromJson<int>(json['reward']),
      progress: serializer.fromJson<int>(json['progress']),
      claimedAt: serializer.fromJson<DateTime?>(json['claimedAt']),
    );
  }
  @override
  Map<String, dynamic> toJson({ValueSerializer? serializer}) {
    serializer ??= driftRuntimeOptions.defaultSerializer;
    return <String, dynamic>{
      'id': serializer.toJson<String>(id),
      'date': serializer.toJson<LocalDate>(date),
      'kind': serializer.toJson<String>(
        $DailyQuestsTable.$converterkind.toJson(kind),
      ),
      'target': serializer.toJson<int>(target),
      'reward': serializer.toJson<int>(reward),
      'progress': serializer.toJson<int>(progress),
      'claimedAt': serializer.toJson<DateTime?>(claimedAt),
    };
  }

  DailyQuestRow copyWith({
    String? id,
    LocalDate? date,
    QuestKind? kind,
    int? target,
    int? reward,
    int? progress,
    Value<DateTime?> claimedAt = const Value.absent(),
  }) => DailyQuestRow(
    id: id ?? this.id,
    date: date ?? this.date,
    kind: kind ?? this.kind,
    target: target ?? this.target,
    reward: reward ?? this.reward,
    progress: progress ?? this.progress,
    claimedAt: claimedAt.present ? claimedAt.value : this.claimedAt,
  );
  DailyQuestRow copyWithCompanion(DailyQuestsCompanion data) {
    return DailyQuestRow(
      id: data.id.present ? data.id.value : this.id,
      date: data.date.present ? data.date.value : this.date,
      kind: data.kind.present ? data.kind.value : this.kind,
      target: data.target.present ? data.target.value : this.target,
      reward: data.reward.present ? data.reward.value : this.reward,
      progress: data.progress.present ? data.progress.value : this.progress,
      claimedAt: data.claimedAt.present ? data.claimedAt.value : this.claimedAt,
    );
  }

  @override
  String toString() {
    return (StringBuffer('DailyQuestRow(')
          ..write('id: $id, ')
          ..write('date: $date, ')
          ..write('kind: $kind, ')
          ..write('target: $target, ')
          ..write('reward: $reward, ')
          ..write('progress: $progress, ')
          ..write('claimedAt: $claimedAt')
          ..write(')'))
        .toString();
  }

  @override
  int get hashCode =>
      Object.hash(id, date, kind, target, reward, progress, claimedAt);
  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      (other is DailyQuestRow &&
          other.id == this.id &&
          other.date == this.date &&
          other.kind == this.kind &&
          other.target == this.target &&
          other.reward == this.reward &&
          other.progress == this.progress &&
          other.claimedAt == this.claimedAt);
}

class DailyQuestsCompanion extends UpdateCompanion<DailyQuestRow> {
  final Value<String> id;
  final Value<LocalDate> date;
  final Value<QuestKind> kind;
  final Value<int> target;
  final Value<int> reward;
  final Value<int> progress;
  final Value<DateTime?> claimedAt;
  final Value<int> rowid;
  const DailyQuestsCompanion({
    this.id = const Value.absent(),
    this.date = const Value.absent(),
    this.kind = const Value.absent(),
    this.target = const Value.absent(),
    this.reward = const Value.absent(),
    this.progress = const Value.absent(),
    this.claimedAt = const Value.absent(),
    this.rowid = const Value.absent(),
  });
  DailyQuestsCompanion.insert({
    required String id,
    required LocalDate date,
    required QuestKind kind,
    required int target,
    required int reward,
    required int progress,
    this.claimedAt = const Value.absent(),
    this.rowid = const Value.absent(),
  }) : id = Value(id),
       date = Value(date),
       kind = Value(kind),
       target = Value(target),
       reward = Value(reward),
       progress = Value(progress);
  static Insertable<DailyQuestRow> custom({
    Expression<String>? id,
    Expression<String>? date,
    Expression<String>? kind,
    Expression<int>? target,
    Expression<int>? reward,
    Expression<int>? progress,
    Expression<int>? claimedAt,
    Expression<int>? rowid,
  }) {
    return RawValuesInsertable({
      if (id != null) 'id': id,
      if (date != null) 'date': date,
      if (kind != null) 'kind': kind,
      if (target != null) 'target': target,
      if (reward != null) 'reward': reward,
      if (progress != null) 'progress': progress,
      if (claimedAt != null) 'claimed_at': claimedAt,
      if (rowid != null) 'rowid': rowid,
    });
  }

  DailyQuestsCompanion copyWith({
    Value<String>? id,
    Value<LocalDate>? date,
    Value<QuestKind>? kind,
    Value<int>? target,
    Value<int>? reward,
    Value<int>? progress,
    Value<DateTime?>? claimedAt,
    Value<int>? rowid,
  }) {
    return DailyQuestsCompanion(
      id: id ?? this.id,
      date: date ?? this.date,
      kind: kind ?? this.kind,
      target: target ?? this.target,
      reward: reward ?? this.reward,
      progress: progress ?? this.progress,
      claimedAt: claimedAt ?? this.claimedAt,
      rowid: rowid ?? this.rowid,
    );
  }

  @override
  Map<String, Expression> toColumns(bool nullToAbsent) {
    final map = <String, Expression>{};
    if (id.present) {
      map['id'] = Variable<String>(id.value);
    }
    if (date.present) {
      map['date'] = Variable<String>(
        $DailyQuestsTable.$converterdate.toSql(date.value),
      );
    }
    if (kind.present) {
      map['kind'] = Variable<String>(
        $DailyQuestsTable.$converterkind.toSql(kind.value),
      );
    }
    if (target.present) {
      map['target'] = Variable<int>(target.value);
    }
    if (reward.present) {
      map['reward'] = Variable<int>(reward.value);
    }
    if (progress.present) {
      map['progress'] = Variable<int>(progress.value);
    }
    if (claimedAt.present) {
      map['claimed_at'] = Variable<int>(
        $DailyQuestsTable.$converterclaimedAtn.toSql(claimedAt.value),
      );
    }
    if (rowid.present) {
      map['rowid'] = Variable<int>(rowid.value);
    }
    return map;
  }

  @override
  String toString() {
    return (StringBuffer('DailyQuestsCompanion(')
          ..write('id: $id, ')
          ..write('date: $date, ')
          ..write('kind: $kind, ')
          ..write('target: $target, ')
          ..write('reward: $reward, ')
          ..write('progress: $progress, ')
          ..write('claimedAt: $claimedAt, ')
          ..write('rowid: $rowid')
          ..write(')'))
        .toString();
  }
}

class $SoundClipsTable extends SoundClips
    with TableInfo<$SoundClipsTable, SoundClipRow> {
  @override
  final GeneratedDatabase attachedDatabase;
  final String? _alias;
  $SoundClipsTable(this.attachedDatabase, [this._alias]);
  static const VerificationMeta _idMeta = const VerificationMeta('id');
  @override
  late final GeneratedColumn<String> id = GeneratedColumn<String>(
    'id',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _nightIdMeta = const VerificationMeta(
    'nightId',
  );
  @override
  late final GeneratedColumn<String> nightId = GeneratedColumn<String>(
    'night_id',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: true,
  );
  @override
  late final GeneratedColumnWithTypeConverter<SoundKind, String> kind =
      GeneratedColumn<String>(
        'kind',
        aliasedName,
        false,
        type: DriftSqlType.string,
        requiredDuringInsert: true,
      ).withConverter<SoundKind>($SoundClipsTable.$converterkind);
  @override
  late final GeneratedColumnWithTypeConverter<DateTime, int> startedAt =
      GeneratedColumn<int>(
        'started_at',
        aliasedName,
        false,
        type: DriftSqlType.int,
        requiredDuringInsert: true,
      ).withConverter<DateTime>($SoundClipsTable.$converterstartedAt);
  @override
  late final GeneratedColumnWithTypeConverter<Duration, int> length =
      GeneratedColumn<int>(
        'length',
        aliasedName,
        false,
        type: DriftSqlType.int,
        requiredDuringInsert: true,
      ).withConverter<Duration>($SoundClipsTable.$converterlength);
  static const VerificationMeta _fileNameMeta = const VerificationMeta(
    'fileName',
  );
  @override
  late final GeneratedColumn<String> fileName = GeneratedColumn<String>(
    'file_name',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: true,
    defaultConstraints: GeneratedColumn.constraintIsAlways('UNIQUE'),
  );
  static const VerificationMeta _transcriptMeta = const VerificationMeta(
    'transcript',
  );
  @override
  late final GeneratedColumn<String> transcript = GeneratedColumn<String>(
    'transcript',
    aliasedName,
    true,
    type: DriftSqlType.string,
    requiredDuringInsert: false,
  );
  @override
  List<GeneratedColumn> get $columns => [
    id,
    nightId,
    kind,
    startedAt,
    length,
    fileName,
    transcript,
  ];
  @override
  String get aliasedName => _alias ?? actualTableName;
  @override
  String get actualTableName => $name;
  static const String $name = 'sound_clips';
  @override
  VerificationContext validateIntegrity(
    Insertable<SoundClipRow> instance, {
    bool isInserting = false,
  }) {
    final context = VerificationContext();
    final data = instance.toColumns(true);
    if (data.containsKey('id')) {
      context.handle(_idMeta, id.isAcceptableOrUnknown(data['id']!, _idMeta));
    } else if (isInserting) {
      context.missing(_idMeta);
    }
    if (data.containsKey('night_id')) {
      context.handle(
        _nightIdMeta,
        nightId.isAcceptableOrUnknown(data['night_id']!, _nightIdMeta),
      );
    } else if (isInserting) {
      context.missing(_nightIdMeta);
    }
    if (data.containsKey('file_name')) {
      context.handle(
        _fileNameMeta,
        fileName.isAcceptableOrUnknown(data['file_name']!, _fileNameMeta),
      );
    } else if (isInserting) {
      context.missing(_fileNameMeta);
    }
    if (data.containsKey('transcript')) {
      context.handle(
        _transcriptMeta,
        transcript.isAcceptableOrUnknown(data['transcript']!, _transcriptMeta),
      );
    }
    return context;
  }

  @override
  Set<GeneratedColumn> get $primaryKey => {id};
  @override
  SoundClipRow map(Map<String, dynamic> data, {String? tablePrefix}) {
    final effectivePrefix = tablePrefix != null ? '$tablePrefix.' : '';
    return SoundClipRow(
      id: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}id'],
      )!,
      nightId: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}night_id'],
      )!,
      kind: $SoundClipsTable.$converterkind.fromSql(
        attachedDatabase.typeMapping.read(
          DriftSqlType.string,
          data['${effectivePrefix}kind'],
        )!,
      ),
      startedAt: $SoundClipsTable.$converterstartedAt.fromSql(
        attachedDatabase.typeMapping.read(
          DriftSqlType.int,
          data['${effectivePrefix}started_at'],
        )!,
      ),
      length: $SoundClipsTable.$converterlength.fromSql(
        attachedDatabase.typeMapping.read(
          DriftSqlType.int,
          data['${effectivePrefix}length'],
        )!,
      ),
      fileName: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}file_name'],
      )!,
      transcript: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}transcript'],
      ),
    );
  }

  @override
  $SoundClipsTable createAlias(String alias) {
    return $SoundClipsTable(attachedDatabase, alias);
  }

  static JsonTypeConverter2<SoundKind, String, String> $converterkind =
      const EnumNameConverter<SoundKind>(SoundKind.values);
  static TypeConverter<DateTime, int> $converterstartedAt =
      const UtcConverter();
  static TypeConverter<Duration, int> $converterlength =
      const DurationConverter();
  @override
  bool get isStrict => true;
}

class SoundClipRow extends DataClass implements Insertable<SoundClipRow> {
  final String id;

  /// Not a foreign key. A clip outlives a night that is discarded, so the user
  /// can still find it and delete its file.
  final String nightId;
  final SoundKind kind;
  final DateTime startedAt;
  final Duration length;
  final String fileName;
  final String? transcript;
  const SoundClipRow({
    required this.id,
    required this.nightId,
    required this.kind,
    required this.startedAt,
    required this.length,
    required this.fileName,
    this.transcript,
  });
  @override
  Map<String, Expression> toColumns(bool nullToAbsent) {
    final map = <String, Expression>{};
    map['id'] = Variable<String>(id);
    map['night_id'] = Variable<String>(nightId);
    {
      map['kind'] = Variable<String>(
        $SoundClipsTable.$converterkind.toSql(kind),
      );
    }
    {
      map['started_at'] = Variable<int>(
        $SoundClipsTable.$converterstartedAt.toSql(startedAt),
      );
    }
    {
      map['length'] = Variable<int>(
        $SoundClipsTable.$converterlength.toSql(length),
      );
    }
    map['file_name'] = Variable<String>(fileName);
    if (!nullToAbsent || transcript != null) {
      map['transcript'] = Variable<String>(transcript);
    }
    return map;
  }

  SoundClipsCompanion toCompanion(bool nullToAbsent) {
    return SoundClipsCompanion(
      id: Value(id),
      nightId: Value(nightId),
      kind: Value(kind),
      startedAt: Value(startedAt),
      length: Value(length),
      fileName: Value(fileName),
      transcript: transcript == null && nullToAbsent
          ? const Value.absent()
          : Value(transcript),
    );
  }

  factory SoundClipRow.fromJson(
    Map<String, dynamic> json, {
    ValueSerializer? serializer,
  }) {
    serializer ??= driftRuntimeOptions.defaultSerializer;
    return SoundClipRow(
      id: serializer.fromJson<String>(json['id']),
      nightId: serializer.fromJson<String>(json['nightId']),
      kind: $SoundClipsTable.$converterkind.fromJson(
        serializer.fromJson<String>(json['kind']),
      ),
      startedAt: serializer.fromJson<DateTime>(json['startedAt']),
      length: serializer.fromJson<Duration>(json['length']),
      fileName: serializer.fromJson<String>(json['fileName']),
      transcript: serializer.fromJson<String?>(json['transcript']),
    );
  }
  @override
  Map<String, dynamic> toJson({ValueSerializer? serializer}) {
    serializer ??= driftRuntimeOptions.defaultSerializer;
    return <String, dynamic>{
      'id': serializer.toJson<String>(id),
      'nightId': serializer.toJson<String>(nightId),
      'kind': serializer.toJson<String>(
        $SoundClipsTable.$converterkind.toJson(kind),
      ),
      'startedAt': serializer.toJson<DateTime>(startedAt),
      'length': serializer.toJson<Duration>(length),
      'fileName': serializer.toJson<String>(fileName),
      'transcript': serializer.toJson<String?>(transcript),
    };
  }

  SoundClipRow copyWith({
    String? id,
    String? nightId,
    SoundKind? kind,
    DateTime? startedAt,
    Duration? length,
    String? fileName,
    Value<String?> transcript = const Value.absent(),
  }) => SoundClipRow(
    id: id ?? this.id,
    nightId: nightId ?? this.nightId,
    kind: kind ?? this.kind,
    startedAt: startedAt ?? this.startedAt,
    length: length ?? this.length,
    fileName: fileName ?? this.fileName,
    transcript: transcript.present ? transcript.value : this.transcript,
  );
  SoundClipRow copyWithCompanion(SoundClipsCompanion data) {
    return SoundClipRow(
      id: data.id.present ? data.id.value : this.id,
      nightId: data.nightId.present ? data.nightId.value : this.nightId,
      kind: data.kind.present ? data.kind.value : this.kind,
      startedAt: data.startedAt.present ? data.startedAt.value : this.startedAt,
      length: data.length.present ? data.length.value : this.length,
      fileName: data.fileName.present ? data.fileName.value : this.fileName,
      transcript: data.transcript.present
          ? data.transcript.value
          : this.transcript,
    );
  }

  @override
  String toString() {
    return (StringBuffer('SoundClipRow(')
          ..write('id: $id, ')
          ..write('nightId: $nightId, ')
          ..write('kind: $kind, ')
          ..write('startedAt: $startedAt, ')
          ..write('length: $length, ')
          ..write('fileName: $fileName, ')
          ..write('transcript: $transcript')
          ..write(')'))
        .toString();
  }

  @override
  int get hashCode =>
      Object.hash(id, nightId, kind, startedAt, length, fileName, transcript);
  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      (other is SoundClipRow &&
          other.id == this.id &&
          other.nightId == this.nightId &&
          other.kind == this.kind &&
          other.startedAt == this.startedAt &&
          other.length == this.length &&
          other.fileName == this.fileName &&
          other.transcript == this.transcript);
}

class SoundClipsCompanion extends UpdateCompanion<SoundClipRow> {
  final Value<String> id;
  final Value<String> nightId;
  final Value<SoundKind> kind;
  final Value<DateTime> startedAt;
  final Value<Duration> length;
  final Value<String> fileName;
  final Value<String?> transcript;
  final Value<int> rowid;
  const SoundClipsCompanion({
    this.id = const Value.absent(),
    this.nightId = const Value.absent(),
    this.kind = const Value.absent(),
    this.startedAt = const Value.absent(),
    this.length = const Value.absent(),
    this.fileName = const Value.absent(),
    this.transcript = const Value.absent(),
    this.rowid = const Value.absent(),
  });
  SoundClipsCompanion.insert({
    required String id,
    required String nightId,
    required SoundKind kind,
    required DateTime startedAt,
    required Duration length,
    required String fileName,
    this.transcript = const Value.absent(),
    this.rowid = const Value.absent(),
  }) : id = Value(id),
       nightId = Value(nightId),
       kind = Value(kind),
       startedAt = Value(startedAt),
       length = Value(length),
       fileName = Value(fileName);
  static Insertable<SoundClipRow> custom({
    Expression<String>? id,
    Expression<String>? nightId,
    Expression<String>? kind,
    Expression<int>? startedAt,
    Expression<int>? length,
    Expression<String>? fileName,
    Expression<String>? transcript,
    Expression<int>? rowid,
  }) {
    return RawValuesInsertable({
      if (id != null) 'id': id,
      if (nightId != null) 'night_id': nightId,
      if (kind != null) 'kind': kind,
      if (startedAt != null) 'started_at': startedAt,
      if (length != null) 'length': length,
      if (fileName != null) 'file_name': fileName,
      if (transcript != null) 'transcript': transcript,
      if (rowid != null) 'rowid': rowid,
    });
  }

  SoundClipsCompanion copyWith({
    Value<String>? id,
    Value<String>? nightId,
    Value<SoundKind>? kind,
    Value<DateTime>? startedAt,
    Value<Duration>? length,
    Value<String>? fileName,
    Value<String?>? transcript,
    Value<int>? rowid,
  }) {
    return SoundClipsCompanion(
      id: id ?? this.id,
      nightId: nightId ?? this.nightId,
      kind: kind ?? this.kind,
      startedAt: startedAt ?? this.startedAt,
      length: length ?? this.length,
      fileName: fileName ?? this.fileName,
      transcript: transcript ?? this.transcript,
      rowid: rowid ?? this.rowid,
    );
  }

  @override
  Map<String, Expression> toColumns(bool nullToAbsent) {
    final map = <String, Expression>{};
    if (id.present) {
      map['id'] = Variable<String>(id.value);
    }
    if (nightId.present) {
      map['night_id'] = Variable<String>(nightId.value);
    }
    if (kind.present) {
      map['kind'] = Variable<String>(
        $SoundClipsTable.$converterkind.toSql(kind.value),
      );
    }
    if (startedAt.present) {
      map['started_at'] = Variable<int>(
        $SoundClipsTable.$converterstartedAt.toSql(startedAt.value),
      );
    }
    if (length.present) {
      map['length'] = Variable<int>(
        $SoundClipsTable.$converterlength.toSql(length.value),
      );
    }
    if (fileName.present) {
      map['file_name'] = Variable<String>(fileName.value);
    }
    if (transcript.present) {
      map['transcript'] = Variable<String>(transcript.value);
    }
    if (rowid.present) {
      map['rowid'] = Variable<int>(rowid.value);
    }
    return map;
  }

  @override
  String toString() {
    return (StringBuffer('SoundClipsCompanion(')
          ..write('id: $id, ')
          ..write('nightId: $nightId, ')
          ..write('kind: $kind, ')
          ..write('startedAt: $startedAt, ')
          ..write('length: $length, ')
          ..write('fileName: $fileName, ')
          ..write('transcript: $transcript, ')
          ..write('rowid: $rowid')
          ..write(')'))
        .toString();
  }
}

class $StoreChecksTable extends StoreChecks
    with TableInfo<$StoreChecksTable, StoreCheckRow> {
  @override
  final GeneratedDatabase attachedDatabase;
  final String? _alias;
  $StoreChecksTable(this.attachedDatabase, [this._alias]);
  static const VerificationMeta _idMeta = const VerificationMeta('id');
  @override
  late final GeneratedColumn<int> id = GeneratedColumn<int>(
    'id',
    aliasedName,
    false,
    type: DriftSqlType.int,
    requiredDuringInsert: false,
  );
  @override
  late final GeneratedColumnWithTypeConverter<DateTime, int> checkedAt =
      GeneratedColumn<int>(
        'checked_at',
        aliasedName,
        false,
        type: DriftSqlType.int,
        requiredDuringInsert: true,
      ).withConverter<DateTime>($StoreChecksTable.$convertercheckedAt);
  @override
  late final GeneratedColumnWithTypeConverter<PlanKind?, String> plan =
      GeneratedColumn<String>(
        'plan',
        aliasedName,
        true,
        type: DriftSqlType.string,
        requiredDuringInsert: false,
      ).withConverter<PlanKind?>($StoreChecksTable.$converterplann);
  @override
  late final GeneratedColumnWithTypeConverter<DateTime?, int> expiresAt =
      GeneratedColumn<int>(
        'expires_at',
        aliasedName,
        true,
        type: DriftSqlType.int,
        requiredDuringInsert: false,
      ).withConverter<DateTime?>($StoreChecksTable.$converterexpiresAtn);
  @override
  List<GeneratedColumn> get $columns => [id, checkedAt, plan, expiresAt];
  @override
  String get aliasedName => _alias ?? actualTableName;
  @override
  String get actualTableName => $name;
  static const String $name = 'store_checks';
  @override
  VerificationContext validateIntegrity(
    Insertable<StoreCheckRow> instance, {
    bool isInserting = false,
  }) {
    final context = VerificationContext();
    final data = instance.toColumns(true);
    if (data.containsKey('id')) {
      context.handle(_idMeta, id.isAcceptableOrUnknown(data['id']!, _idMeta));
    }
    return context;
  }

  @override
  Set<GeneratedColumn> get $primaryKey => {id};
  @override
  StoreCheckRow map(Map<String, dynamic> data, {String? tablePrefix}) {
    final effectivePrefix = tablePrefix != null ? '$tablePrefix.' : '';
    return StoreCheckRow(
      id: attachedDatabase.typeMapping.read(
        DriftSqlType.int,
        data['${effectivePrefix}id'],
      )!,
      checkedAt: $StoreChecksTable.$convertercheckedAt.fromSql(
        attachedDatabase.typeMapping.read(
          DriftSqlType.int,
          data['${effectivePrefix}checked_at'],
        )!,
      ),
      plan: $StoreChecksTable.$converterplann.fromSql(
        attachedDatabase.typeMapping.read(
          DriftSqlType.string,
          data['${effectivePrefix}plan'],
        ),
      ),
      expiresAt: $StoreChecksTable.$converterexpiresAtn.fromSql(
        attachedDatabase.typeMapping.read(
          DriftSqlType.int,
          data['${effectivePrefix}expires_at'],
        ),
      ),
    );
  }

  @override
  $StoreChecksTable createAlias(String alias) {
    return $StoreChecksTable(attachedDatabase, alias);
  }

  static TypeConverter<DateTime, int> $convertercheckedAt =
      const UtcConverter();
  static JsonTypeConverter2<PlanKind, String, String> $converterplan =
      const EnumNameConverter<PlanKind>(PlanKind.values);
  static JsonTypeConverter2<PlanKind?, String?, String?> $converterplann =
      JsonTypeConverter2.asNullable($converterplan);
  static TypeConverter<DateTime, int> $converterexpiresAt =
      const UtcConverter();
  static TypeConverter<DateTime?, int?> $converterexpiresAtn =
      NullAwareTypeConverter.wrap($converterexpiresAt);
  @override
  bool get isStrict => true;
}

class StoreCheckRow extends DataClass implements Insertable<StoreCheckRow> {
  final int id;
  final DateTime checkedAt;

  /// Both null without a subscription.
  final PlanKind? plan;
  final DateTime? expiresAt;
  const StoreCheckRow({
    required this.id,
    required this.checkedAt,
    this.plan,
    this.expiresAt,
  });
  @override
  Map<String, Expression> toColumns(bool nullToAbsent) {
    final map = <String, Expression>{};
    map['id'] = Variable<int>(id);
    {
      map['checked_at'] = Variable<int>(
        $StoreChecksTable.$convertercheckedAt.toSql(checkedAt),
      );
    }
    if (!nullToAbsent || plan != null) {
      map['plan'] = Variable<String>(
        $StoreChecksTable.$converterplann.toSql(plan),
      );
    }
    if (!nullToAbsent || expiresAt != null) {
      map['expires_at'] = Variable<int>(
        $StoreChecksTable.$converterexpiresAtn.toSql(expiresAt),
      );
    }
    return map;
  }

  StoreChecksCompanion toCompanion(bool nullToAbsent) {
    return StoreChecksCompanion(
      id: Value(id),
      checkedAt: Value(checkedAt),
      plan: plan == null && nullToAbsent ? const Value.absent() : Value(plan),
      expiresAt: expiresAt == null && nullToAbsent
          ? const Value.absent()
          : Value(expiresAt),
    );
  }

  factory StoreCheckRow.fromJson(
    Map<String, dynamic> json, {
    ValueSerializer? serializer,
  }) {
    serializer ??= driftRuntimeOptions.defaultSerializer;
    return StoreCheckRow(
      id: serializer.fromJson<int>(json['id']),
      checkedAt: serializer.fromJson<DateTime>(json['checkedAt']),
      plan: $StoreChecksTable.$converterplann.fromJson(
        serializer.fromJson<String?>(json['plan']),
      ),
      expiresAt: serializer.fromJson<DateTime?>(json['expiresAt']),
    );
  }
  @override
  Map<String, dynamic> toJson({ValueSerializer? serializer}) {
    serializer ??= driftRuntimeOptions.defaultSerializer;
    return <String, dynamic>{
      'id': serializer.toJson<int>(id),
      'checkedAt': serializer.toJson<DateTime>(checkedAt),
      'plan': serializer.toJson<String?>(
        $StoreChecksTable.$converterplann.toJson(plan),
      ),
      'expiresAt': serializer.toJson<DateTime?>(expiresAt),
    };
  }

  StoreCheckRow copyWith({
    int? id,
    DateTime? checkedAt,
    Value<PlanKind?> plan = const Value.absent(),
    Value<DateTime?> expiresAt = const Value.absent(),
  }) => StoreCheckRow(
    id: id ?? this.id,
    checkedAt: checkedAt ?? this.checkedAt,
    plan: plan.present ? plan.value : this.plan,
    expiresAt: expiresAt.present ? expiresAt.value : this.expiresAt,
  );
  StoreCheckRow copyWithCompanion(StoreChecksCompanion data) {
    return StoreCheckRow(
      id: data.id.present ? data.id.value : this.id,
      checkedAt: data.checkedAt.present ? data.checkedAt.value : this.checkedAt,
      plan: data.plan.present ? data.plan.value : this.plan,
      expiresAt: data.expiresAt.present ? data.expiresAt.value : this.expiresAt,
    );
  }

  @override
  String toString() {
    return (StringBuffer('StoreCheckRow(')
          ..write('id: $id, ')
          ..write('checkedAt: $checkedAt, ')
          ..write('plan: $plan, ')
          ..write('expiresAt: $expiresAt')
          ..write(')'))
        .toString();
  }

  @override
  int get hashCode => Object.hash(id, checkedAt, plan, expiresAt);
  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      (other is StoreCheckRow &&
          other.id == this.id &&
          other.checkedAt == this.checkedAt &&
          other.plan == this.plan &&
          other.expiresAt == this.expiresAt);
}

class StoreChecksCompanion extends UpdateCompanion<StoreCheckRow> {
  final Value<int> id;
  final Value<DateTime> checkedAt;
  final Value<PlanKind?> plan;
  final Value<DateTime?> expiresAt;
  const StoreChecksCompanion({
    this.id = const Value.absent(),
    this.checkedAt = const Value.absent(),
    this.plan = const Value.absent(),
    this.expiresAt = const Value.absent(),
  });
  StoreChecksCompanion.insert({
    this.id = const Value.absent(),
    required DateTime checkedAt,
    this.plan = const Value.absent(),
    this.expiresAt = const Value.absent(),
  }) : checkedAt = Value(checkedAt);
  static Insertable<StoreCheckRow> custom({
    Expression<int>? id,
    Expression<int>? checkedAt,
    Expression<String>? plan,
    Expression<int>? expiresAt,
  }) {
    return RawValuesInsertable({
      if (id != null) 'id': id,
      if (checkedAt != null) 'checked_at': checkedAt,
      if (plan != null) 'plan': plan,
      if (expiresAt != null) 'expires_at': expiresAt,
    });
  }

  StoreChecksCompanion copyWith({
    Value<int>? id,
    Value<DateTime>? checkedAt,
    Value<PlanKind?>? plan,
    Value<DateTime?>? expiresAt,
  }) {
    return StoreChecksCompanion(
      id: id ?? this.id,
      checkedAt: checkedAt ?? this.checkedAt,
      plan: plan ?? this.plan,
      expiresAt: expiresAt ?? this.expiresAt,
    );
  }

  @override
  Map<String, Expression> toColumns(bool nullToAbsent) {
    final map = <String, Expression>{};
    if (id.present) {
      map['id'] = Variable<int>(id.value);
    }
    if (checkedAt.present) {
      map['checked_at'] = Variable<int>(
        $StoreChecksTable.$convertercheckedAt.toSql(checkedAt.value),
      );
    }
    if (plan.present) {
      map['plan'] = Variable<String>(
        $StoreChecksTable.$converterplann.toSql(plan.value),
      );
    }
    if (expiresAt.present) {
      map['expires_at'] = Variable<int>(
        $StoreChecksTable.$converterexpiresAtn.toSql(expiresAt.value),
      );
    }
    return map;
  }

  @override
  String toString() {
    return (StringBuffer('StoreChecksCompanion(')
          ..write('id: $id, ')
          ..write('checkedAt: $checkedAt, ')
          ..write('plan: $plan, ')
          ..write('expiresAt: $expiresAt')
          ..write(')'))
        .toString();
  }
}

class $OwnedPacksTable extends OwnedPacks
    with TableInfo<$OwnedPacksTable, OwnedPackRow> {
  @override
  final GeneratedDatabase attachedDatabase;
  final String? _alias;
  $OwnedPacksTable(this.attachedDatabase, [this._alias]);
  static const VerificationMeta _packIdMeta = const VerificationMeta('packId');
  @override
  late final GeneratedColumn<String> packId = GeneratedColumn<String>(
    'pack_id',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: true,
  );
  @override
  List<GeneratedColumn> get $columns => [packId];
  @override
  String get aliasedName => _alias ?? actualTableName;
  @override
  String get actualTableName => $name;
  static const String $name = 'owned_packs';
  @override
  VerificationContext validateIntegrity(
    Insertable<OwnedPackRow> instance, {
    bool isInserting = false,
  }) {
    final context = VerificationContext();
    final data = instance.toColumns(true);
    if (data.containsKey('pack_id')) {
      context.handle(
        _packIdMeta,
        packId.isAcceptableOrUnknown(data['pack_id']!, _packIdMeta),
      );
    } else if (isInserting) {
      context.missing(_packIdMeta);
    }
    return context;
  }

  @override
  Set<GeneratedColumn> get $primaryKey => {packId};
  @override
  OwnedPackRow map(Map<String, dynamic> data, {String? tablePrefix}) {
    final effectivePrefix = tablePrefix != null ? '$tablePrefix.' : '';
    return OwnedPackRow(
      packId: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}pack_id'],
      )!,
    );
  }

  @override
  $OwnedPacksTable createAlias(String alias) {
    return $OwnedPacksTable(attachedDatabase, alias);
  }

  @override
  bool get isStrict => true;
}

class OwnedPackRow extends DataClass implements Insertable<OwnedPackRow> {
  final String packId;
  const OwnedPackRow({required this.packId});
  @override
  Map<String, Expression> toColumns(bool nullToAbsent) {
    final map = <String, Expression>{};
    map['pack_id'] = Variable<String>(packId);
    return map;
  }

  OwnedPacksCompanion toCompanion(bool nullToAbsent) {
    return OwnedPacksCompanion(packId: Value(packId));
  }

  factory OwnedPackRow.fromJson(
    Map<String, dynamic> json, {
    ValueSerializer? serializer,
  }) {
    serializer ??= driftRuntimeOptions.defaultSerializer;
    return OwnedPackRow(packId: serializer.fromJson<String>(json['packId']));
  }
  @override
  Map<String, dynamic> toJson({ValueSerializer? serializer}) {
    serializer ??= driftRuntimeOptions.defaultSerializer;
    return <String, dynamic>{'packId': serializer.toJson<String>(packId)};
  }

  OwnedPackRow copyWith({String? packId}) =>
      OwnedPackRow(packId: packId ?? this.packId);
  OwnedPackRow copyWithCompanion(OwnedPacksCompanion data) {
    return OwnedPackRow(
      packId: data.packId.present ? data.packId.value : this.packId,
    );
  }

  @override
  String toString() {
    return (StringBuffer('OwnedPackRow(')
          ..write('packId: $packId')
          ..write(')'))
        .toString();
  }

  @override
  int get hashCode => packId.hashCode;
  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      (other is OwnedPackRow && other.packId == this.packId);
}

class OwnedPacksCompanion extends UpdateCompanion<OwnedPackRow> {
  final Value<String> packId;
  final Value<int> rowid;
  const OwnedPacksCompanion({
    this.packId = const Value.absent(),
    this.rowid = const Value.absent(),
  });
  OwnedPacksCompanion.insert({
    required String packId,
    this.rowid = const Value.absent(),
  }) : packId = Value(packId);
  static Insertable<OwnedPackRow> custom({
    Expression<String>? packId,
    Expression<int>? rowid,
  }) {
    return RawValuesInsertable({
      if (packId != null) 'pack_id': packId,
      if (rowid != null) 'rowid': rowid,
    });
  }

  OwnedPacksCompanion copyWith({Value<String>? packId, Value<int>? rowid}) {
    return OwnedPacksCompanion(
      packId: packId ?? this.packId,
      rowid: rowid ?? this.rowid,
    );
  }

  @override
  Map<String, Expression> toColumns(bool nullToAbsent) {
    final map = <String, Expression>{};
    if (packId.present) {
      map['pack_id'] = Variable<String>(packId.value);
    }
    if (rowid.present) {
      map['rowid'] = Variable<int>(rowid.value);
    }
    return map;
  }

  @override
  String toString() {
    return (StringBuffer('OwnedPacksCompanion(')
          ..write('packId: $packId, ')
          ..write('rowid: $rowid')
          ..write(')'))
        .toString();
  }
}

class $OutboxEntriesTable extends OutboxEntries
    with TableInfo<$OutboxEntriesTable, OutboxRow> {
  @override
  final GeneratedDatabase attachedDatabase;
  final String? _alias;
  $OutboxEntriesTable(this.attachedDatabase, [this._alias]);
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
  static const VerificationMeta _topicMeta = const VerificationMeta('topic');
  @override
  late final GeneratedColumn<String> topic = GeneratedColumn<String>(
    'topic',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _keyMeta = const VerificationMeta('key');
  @override
  late final GeneratedColumn<String> key = GeneratedColumn<String>(
    'key',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _payloadMeta = const VerificationMeta(
    'payload',
  );
  @override
  late final GeneratedColumn<String> payload = GeneratedColumn<String>(
    'payload',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: true,
  );
  @override
  late final GeneratedColumnWithTypeConverter<DateTime, int> createdAt =
      GeneratedColumn<int>(
        'created_at',
        aliasedName,
        false,
        type: DriftSqlType.int,
        requiredDuringInsert: true,
      ).withConverter<DateTime>($OutboxEntriesTable.$convertercreatedAt);
  static const VerificationMeta _attemptsMeta = const VerificationMeta(
    'attempts',
  );
  @override
  late final GeneratedColumn<int> attempts = GeneratedColumn<int>(
    'attempts',
    aliasedName,
    false,
    type: DriftSqlType.int,
    requiredDuringInsert: false,
    defaultValue: const Constant(0),
  );
  @override
  late final GeneratedColumnWithTypeConverter<DateTime?, int> retryAt =
      GeneratedColumn<int>(
        'retry_at',
        aliasedName,
        true,
        type: DriftSqlType.int,
        requiredDuringInsert: false,
      ).withConverter<DateTime?>($OutboxEntriesTable.$converterretryAtn);
  @override
  List<GeneratedColumn> get $columns => [
    id,
    topic,
    key,
    payload,
    createdAt,
    attempts,
    retryAt,
  ];
  @override
  String get aliasedName => _alias ?? actualTableName;
  @override
  String get actualTableName => $name;
  static const String $name = 'outbox_entries';
  @override
  VerificationContext validateIntegrity(
    Insertable<OutboxRow> instance, {
    bool isInserting = false,
  }) {
    final context = VerificationContext();
    final data = instance.toColumns(true);
    if (data.containsKey('id')) {
      context.handle(_idMeta, id.isAcceptableOrUnknown(data['id']!, _idMeta));
    }
    if (data.containsKey('topic')) {
      context.handle(
        _topicMeta,
        topic.isAcceptableOrUnknown(data['topic']!, _topicMeta),
      );
    } else if (isInserting) {
      context.missing(_topicMeta);
    }
    if (data.containsKey('key')) {
      context.handle(
        _keyMeta,
        key.isAcceptableOrUnknown(data['key']!, _keyMeta),
      );
    } else if (isInserting) {
      context.missing(_keyMeta);
    }
    if (data.containsKey('payload')) {
      context.handle(
        _payloadMeta,
        payload.isAcceptableOrUnknown(data['payload']!, _payloadMeta),
      );
    } else if (isInserting) {
      context.missing(_payloadMeta);
    }
    if (data.containsKey('attempts')) {
      context.handle(
        _attemptsMeta,
        attempts.isAcceptableOrUnknown(data['attempts']!, _attemptsMeta),
      );
    }
    return context;
  }

  @override
  Set<GeneratedColumn> get $primaryKey => {id};
  @override
  List<Set<GeneratedColumn>> get uniqueKeys => [
    {topic, key},
  ];
  @override
  OutboxRow map(Map<String, dynamic> data, {String? tablePrefix}) {
    final effectivePrefix = tablePrefix != null ? '$tablePrefix.' : '';
    return OutboxRow(
      id: attachedDatabase.typeMapping.read(
        DriftSqlType.int,
        data['${effectivePrefix}id'],
      )!,
      topic: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}topic'],
      )!,
      key: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}key'],
      )!,
      payload: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}payload'],
      )!,
      createdAt: $OutboxEntriesTable.$convertercreatedAt.fromSql(
        attachedDatabase.typeMapping.read(
          DriftSqlType.int,
          data['${effectivePrefix}created_at'],
        )!,
      ),
      attempts: attachedDatabase.typeMapping.read(
        DriftSqlType.int,
        data['${effectivePrefix}attempts'],
      )!,
      retryAt: $OutboxEntriesTable.$converterretryAtn.fromSql(
        attachedDatabase.typeMapping.read(
          DriftSqlType.int,
          data['${effectivePrefix}retry_at'],
        ),
      ),
    );
  }

  @override
  $OutboxEntriesTable createAlias(String alias) {
    return $OutboxEntriesTable(attachedDatabase, alias);
  }

  static TypeConverter<DateTime, int> $convertercreatedAt =
      const UtcConverter();
  static TypeConverter<DateTime, int> $converterretryAt = const UtcConverter();
  static TypeConverter<DateTime?, int?> $converterretryAtn =
      NullAwareTypeConverter.wrap($converterretryAt);
  @override
  bool get isStrict => true;
}

class OutboxRow extends DataClass implements Insertable<OutboxRow> {
  /// Grows and is never used again, so it gives the order. An entry that was
  /// replaced while it was being sent has a new id.
  final int id;
  final String topic;
  final String key;
  final String payload;
  final DateTime createdAt;
  final int attempts;

  /// Not to be sent before this. Null until sending has failed, so that a wrong
  /// clock cannot hold back a new entry.
  final DateTime? retryAt;
  const OutboxRow({
    required this.id,
    required this.topic,
    required this.key,
    required this.payload,
    required this.createdAt,
    required this.attempts,
    this.retryAt,
  });
  @override
  Map<String, Expression> toColumns(bool nullToAbsent) {
    final map = <String, Expression>{};
    map['id'] = Variable<int>(id);
    map['topic'] = Variable<String>(topic);
    map['key'] = Variable<String>(key);
    map['payload'] = Variable<String>(payload);
    {
      map['created_at'] = Variable<int>(
        $OutboxEntriesTable.$convertercreatedAt.toSql(createdAt),
      );
    }
    map['attempts'] = Variable<int>(attempts);
    if (!nullToAbsent || retryAt != null) {
      map['retry_at'] = Variable<int>(
        $OutboxEntriesTable.$converterretryAtn.toSql(retryAt),
      );
    }
    return map;
  }

  OutboxEntriesCompanion toCompanion(bool nullToAbsent) {
    return OutboxEntriesCompanion(
      id: Value(id),
      topic: Value(topic),
      key: Value(key),
      payload: Value(payload),
      createdAt: Value(createdAt),
      attempts: Value(attempts),
      retryAt: retryAt == null && nullToAbsent
          ? const Value.absent()
          : Value(retryAt),
    );
  }

  factory OutboxRow.fromJson(
    Map<String, dynamic> json, {
    ValueSerializer? serializer,
  }) {
    serializer ??= driftRuntimeOptions.defaultSerializer;
    return OutboxRow(
      id: serializer.fromJson<int>(json['id']),
      topic: serializer.fromJson<String>(json['topic']),
      key: serializer.fromJson<String>(json['key']),
      payload: serializer.fromJson<String>(json['payload']),
      createdAt: serializer.fromJson<DateTime>(json['createdAt']),
      attempts: serializer.fromJson<int>(json['attempts']),
      retryAt: serializer.fromJson<DateTime?>(json['retryAt']),
    );
  }
  @override
  Map<String, dynamic> toJson({ValueSerializer? serializer}) {
    serializer ??= driftRuntimeOptions.defaultSerializer;
    return <String, dynamic>{
      'id': serializer.toJson<int>(id),
      'topic': serializer.toJson<String>(topic),
      'key': serializer.toJson<String>(key),
      'payload': serializer.toJson<String>(payload),
      'createdAt': serializer.toJson<DateTime>(createdAt),
      'attempts': serializer.toJson<int>(attempts),
      'retryAt': serializer.toJson<DateTime?>(retryAt),
    };
  }

  OutboxRow copyWith({
    int? id,
    String? topic,
    String? key,
    String? payload,
    DateTime? createdAt,
    int? attempts,
    Value<DateTime?> retryAt = const Value.absent(),
  }) => OutboxRow(
    id: id ?? this.id,
    topic: topic ?? this.topic,
    key: key ?? this.key,
    payload: payload ?? this.payload,
    createdAt: createdAt ?? this.createdAt,
    attempts: attempts ?? this.attempts,
    retryAt: retryAt.present ? retryAt.value : this.retryAt,
  );
  OutboxRow copyWithCompanion(OutboxEntriesCompanion data) {
    return OutboxRow(
      id: data.id.present ? data.id.value : this.id,
      topic: data.topic.present ? data.topic.value : this.topic,
      key: data.key.present ? data.key.value : this.key,
      payload: data.payload.present ? data.payload.value : this.payload,
      createdAt: data.createdAt.present ? data.createdAt.value : this.createdAt,
      attempts: data.attempts.present ? data.attempts.value : this.attempts,
      retryAt: data.retryAt.present ? data.retryAt.value : this.retryAt,
    );
  }

  @override
  String toString() {
    return (StringBuffer('OutboxRow(')
          ..write('id: $id, ')
          ..write('topic: $topic, ')
          ..write('key: $key, ')
          ..write('payload: $payload, ')
          ..write('createdAt: $createdAt, ')
          ..write('attempts: $attempts, ')
          ..write('retryAt: $retryAt')
          ..write(')'))
        .toString();
  }

  @override
  int get hashCode =>
      Object.hash(id, topic, key, payload, createdAt, attempts, retryAt);
  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      (other is OutboxRow &&
          other.id == this.id &&
          other.topic == this.topic &&
          other.key == this.key &&
          other.payload == this.payload &&
          other.createdAt == this.createdAt &&
          other.attempts == this.attempts &&
          other.retryAt == this.retryAt);
}

class OutboxEntriesCompanion extends UpdateCompanion<OutboxRow> {
  final Value<int> id;
  final Value<String> topic;
  final Value<String> key;
  final Value<String> payload;
  final Value<DateTime> createdAt;
  final Value<int> attempts;
  final Value<DateTime?> retryAt;
  const OutboxEntriesCompanion({
    this.id = const Value.absent(),
    this.topic = const Value.absent(),
    this.key = const Value.absent(),
    this.payload = const Value.absent(),
    this.createdAt = const Value.absent(),
    this.attempts = const Value.absent(),
    this.retryAt = const Value.absent(),
  });
  OutboxEntriesCompanion.insert({
    this.id = const Value.absent(),
    required String topic,
    required String key,
    required String payload,
    required DateTime createdAt,
    this.attempts = const Value.absent(),
    this.retryAt = const Value.absent(),
  }) : topic = Value(topic),
       key = Value(key),
       payload = Value(payload),
       createdAt = Value(createdAt);
  static Insertable<OutboxRow> custom({
    Expression<int>? id,
    Expression<String>? topic,
    Expression<String>? key,
    Expression<String>? payload,
    Expression<int>? createdAt,
    Expression<int>? attempts,
    Expression<int>? retryAt,
  }) {
    return RawValuesInsertable({
      if (id != null) 'id': id,
      if (topic != null) 'topic': topic,
      if (key != null) 'key': key,
      if (payload != null) 'payload': payload,
      if (createdAt != null) 'created_at': createdAt,
      if (attempts != null) 'attempts': attempts,
      if (retryAt != null) 'retry_at': retryAt,
    });
  }

  OutboxEntriesCompanion copyWith({
    Value<int>? id,
    Value<String>? topic,
    Value<String>? key,
    Value<String>? payload,
    Value<DateTime>? createdAt,
    Value<int>? attempts,
    Value<DateTime?>? retryAt,
  }) {
    return OutboxEntriesCompanion(
      id: id ?? this.id,
      topic: topic ?? this.topic,
      key: key ?? this.key,
      payload: payload ?? this.payload,
      createdAt: createdAt ?? this.createdAt,
      attempts: attempts ?? this.attempts,
      retryAt: retryAt ?? this.retryAt,
    );
  }

  @override
  Map<String, Expression> toColumns(bool nullToAbsent) {
    final map = <String, Expression>{};
    if (id.present) {
      map['id'] = Variable<int>(id.value);
    }
    if (topic.present) {
      map['topic'] = Variable<String>(topic.value);
    }
    if (key.present) {
      map['key'] = Variable<String>(key.value);
    }
    if (payload.present) {
      map['payload'] = Variable<String>(payload.value);
    }
    if (createdAt.present) {
      map['created_at'] = Variable<int>(
        $OutboxEntriesTable.$convertercreatedAt.toSql(createdAt.value),
      );
    }
    if (attempts.present) {
      map['attempts'] = Variable<int>(attempts.value);
    }
    if (retryAt.present) {
      map['retry_at'] = Variable<int>(
        $OutboxEntriesTable.$converterretryAtn.toSql(retryAt.value),
      );
    }
    return map;
  }

  @override
  String toString() {
    return (StringBuffer('OutboxEntriesCompanion(')
          ..write('id: $id, ')
          ..write('topic: $topic, ')
          ..write('key: $key, ')
          ..write('payload: $payload, ')
          ..write('createdAt: $createdAt, ')
          ..write('attempts: $attempts, ')
          ..write('retryAt: $retryAt')
          ..write(')'))
        .toString();
  }
}

abstract class _$AppDatabase extends GeneratedDatabase {
  _$AppDatabase(QueryExecutor e) : super(e);
  $AppDatabaseManager get managers => $AppDatabaseManager(this);
  late final $SleepPlansTable sleepPlans = $SleepPlansTable(this);
  late final $NightsTable nights = $NightsTable(this);
  late final $OpenStretchesTable openStretches = $OpenStretchesTable(this);
  late final $NightEventsTable nightEvents = $NightEventsTable(this);
  late final $MonsterAttacksTable monsterAttacks = $MonsterAttacksTable(this);
  late final $NightResultsTable nightResults = $NightResultsTable(this);
  late final $ArrivalsTable arrivals = $ArrivalsTable(this);
  late final $InnsTable inns = $InnsTable(this);
  late final $AreasTable areas = $AreasTable(this);
  late final $OwnedDecorationsTable ownedDecorations = $OwnedDecorationsTable(
    this,
  );
  late final $CoinEntriesTable coinEntries = $CoinEntriesTable(this);
  late final $StreaksTable streaks = $StreaksTable(this);
  late final $GuestEntriesTable guestEntries = $GuestEntriesTable(this);
  late final $DailyQuestsTable dailyQuests = $DailyQuestsTable(this);
  late final $SoundClipsTable soundClips = $SoundClipsTable(this);
  late final $StoreChecksTable storeChecks = $StoreChecksTable(this);
  late final $OwnedPacksTable ownedPacks = $OwnedPacksTable(this);
  late final $OutboxEntriesTable outboxEntries = $OutboxEntriesTable(this);
  late final Index nightsByDate = Index(
    'nights_by_date',
    'CREATE INDEX nights_by_date ON nights (date)',
  );
  late final Index dailyQuestsByDate = Index(
    'daily_quests_by_date',
    'CREATE INDEX daily_quests_by_date ON daily_quests (date)',
  );
  late final Index soundClipsByNight = Index(
    'sound_clips_by_night',
    'CREATE INDEX sound_clips_by_night ON sound_clips (night_id)',
  );
  @override
  Iterable<TableInfo<Table, Object?>> get allTables =>
      allSchemaEntities.whereType<TableInfo<Table, Object?>>();
  @override
  List<DatabaseSchemaEntity> get allSchemaEntities => [
    sleepPlans,
    nights,
    openStretches,
    nightEvents,
    monsterAttacks,
    nightResults,
    arrivals,
    inns,
    areas,
    ownedDecorations,
    coinEntries,
    streaks,
    guestEntries,
    dailyQuests,
    soundClips,
    storeChecks,
    ownedPacks,
    outboxEntries,
    nightsByDate,
    dailyQuestsByDate,
    soundClipsByNight,
  ];
  @override
  StreamQueryUpdateRules get streamUpdateRules => const StreamQueryUpdateRules([
    WritePropagation(
      on: TableUpdateQuery.onTableName(
        'nights',
        limitUpdateKind: UpdateKind.delete,
      ),
      result: [TableUpdate('open_stretches', kind: UpdateKind.delete)],
    ),
    WritePropagation(
      on: TableUpdateQuery.onTableName(
        'nights',
        limitUpdateKind: UpdateKind.delete,
      ),
      result: [TableUpdate('night_events', kind: UpdateKind.delete)],
    ),
    WritePropagation(
      on: TableUpdateQuery.onTableName(
        'nights',
        limitUpdateKind: UpdateKind.delete,
      ),
      result: [TableUpdate('monster_attacks', kind: UpdateKind.delete)],
    ),
    WritePropagation(
      on: TableUpdateQuery.onTableName(
        'nights',
        limitUpdateKind: UpdateKind.delete,
      ),
      result: [TableUpdate('night_results', kind: UpdateKind.delete)],
    ),
    WritePropagation(
      on: TableUpdateQuery.onTableName(
        'night_results',
        limitUpdateKind: UpdateKind.delete,
      ),
      result: [TableUpdate('arrivals', kind: UpdateKind.delete)],
    ),
  ]);
}

typedef $$SleepPlansTableCreateCompanionBuilder = SleepPlansCompanion Function({
  Value<int> weekday,
  required int bedtime,
  required int wakeTime,
});
typedef $$SleepPlansTableUpdateCompanionBuilder = SleepPlansCompanion Function({
  Value<int> weekday,
  Value<int> bedtime,
  Value<int> wakeTime,
});

class $$SleepPlansTableFilterComposer
    extends Composer<_$AppDatabase, $SleepPlansTable> {
  $$SleepPlansTableFilterComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  ColumnFilters<int> get weekday => $composableBuilder(
    column: $table.weekday,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<int> get bedtime => $composableBuilder(
    column: $table.bedtime,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<int> get wakeTime => $composableBuilder(
    column: $table.wakeTime,
    builder: (column) => ColumnFilters(column),
  );
}

class $$SleepPlansTableOrderingComposer
    extends Composer<_$AppDatabase, $SleepPlansTable> {
  $$SleepPlansTableOrderingComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  ColumnOrderings<int> get weekday => $composableBuilder(
    column: $table.weekday,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<int> get bedtime => $composableBuilder(
    column: $table.bedtime,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<int> get wakeTime => $composableBuilder(
    column: $table.wakeTime,
    builder: (column) => ColumnOrderings(column),
  );
}

class $$SleepPlansTableAnnotationComposer
    extends Composer<_$AppDatabase, $SleepPlansTable> {
  $$SleepPlansTableAnnotationComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  GeneratedColumn<int> get weekday =>
      $composableBuilder(column: $table.weekday, builder: (column) => column);

  GeneratedColumn<int> get bedtime =>
      $composableBuilder(column: $table.bedtime, builder: (column) => column);

  GeneratedColumn<int> get wakeTime =>
      $composableBuilder(column: $table.wakeTime, builder: (column) => column);
}

class $$SleepPlansTableTableManager
    extends
        RootTableManager<
          _$AppDatabase,
          $SleepPlansTable,
          SleepPlanRow,
          $$SleepPlansTableFilterComposer,
          $$SleepPlansTableOrderingComposer,
          $$SleepPlansTableAnnotationComposer,
          $$SleepPlansTableCreateCompanionBuilder,
          $$SleepPlansTableUpdateCompanionBuilder,
          (
            SleepPlanRow,
            BaseReferences<_$AppDatabase, $SleepPlansTable, SleepPlanRow>,
          ),
          SleepPlanRow,
          PrefetchHooks Function()
        > {
  $$SleepPlansTableTableManager(_$AppDatabase db, $SleepPlansTable table)
    : super(
        TableManagerState(
          db: db,
          table: table,
          createFilteringComposer: () =>
              $$SleepPlansTableFilterComposer($db: db, $table: table),
          createOrderingComposer: () =>
              $$SleepPlansTableOrderingComposer($db: db, $table: table),
          createComputedFieldComposer: () =>
              $$SleepPlansTableAnnotationComposer($db: db, $table: table),
          updateCompanionCallback:
              ({
                Value<int> weekday = const Value.absent(),
                Value<int> bedtime = const Value.absent(),
                Value<int> wakeTime = const Value.absent(),
              }) => SleepPlansCompanion(
                weekday: weekday,
                bedtime: bedtime,
                wakeTime: wakeTime,
              ),
          createCompanionCallback:
              ({
                Value<int> weekday = const Value.absent(),
                required int bedtime,
                required int wakeTime,
              }) => SleepPlansCompanion.insert(
                weekday: weekday,
                bedtime: bedtime,
                wakeTime: wakeTime,
              ),
          withReferenceMapper: (p0) => p0
              .map(
                (e) => (
                  e.readTable<$SleepPlansTable, SleepPlanRow>(table),
                  BaseReferences<_$AppDatabase, $SleepPlansTable, SleepPlanRow>(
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

typedef $$SleepPlansTableProcessedTableManager =
    ProcessedTableManager<
      _$AppDatabase,
      $SleepPlansTable,
      SleepPlanRow,
      $$SleepPlansTableFilterComposer,
      $$SleepPlansTableOrderingComposer,
      $$SleepPlansTableAnnotationComposer,
      $$SleepPlansTableCreateCompanionBuilder,
      $$SleepPlansTableUpdateCompanionBuilder,
      (
        SleepPlanRow,
        BaseReferences<_$AppDatabase, $SleepPlansTable, SleepPlanRow>,
      ),
      SleepPlanRow,
      PrefetchHooks Function()
    >;
typedef $$NightsTableCreateCompanionBuilder = NightsCompanion Function({
  required String id,
  required LocalDate date,
  required DateTime bedtime,
  required DateTime wakeTime,
  required Duration bedtimeOffset,
  required Duration wakeOffset,
  Value<int> rowid,
});
typedef $$NightsTableUpdateCompanionBuilder = NightsCompanion Function({
  Value<String> id,
  Value<LocalDate> date,
  Value<DateTime> bedtime,
  Value<DateTime> wakeTime,
  Value<Duration> bedtimeOffset,
  Value<Duration> wakeOffset,
  Value<int> rowid,
});

final class $$NightsTableReferences
    extends BaseReferences<_$AppDatabase, $NightsTable, NightRow> {
  $$NightsTableReferences(super.$_db, super.$_table, super.$_typedResult);

  static MultiTypedResultKey<$OpenStretchesTable, List<OpenStretchRow>>
  _openStretchesRefsTable(_$AppDatabase db) => MultiTypedResultKey.fromTable(
    db.openStretches,
    aliasName: 'nights__id__open_stretches__night_id',
  );

  $$OpenStretchesTableProcessedTableManager get openStretchesRefs {
    final manager = $$OpenStretchesTableTableManager(
      $_db,
      $_db.openStretches,
    ).filter((f) => f.nightId.id.sqlEquals($_itemColumn<String>('id')!));

    final cache = $_typedResult.readTableOrNull(_openStretchesRefsTable($_db));
    return ProcessedTableManager(
      manager.$state.copyWith(prefetchedData: cache),
    );
  }

  static MultiTypedResultKey<$NightEventsTable, List<NightEventRow>>
  _nightEventsRefsTable(_$AppDatabase db) => MultiTypedResultKey.fromTable(
    db.nightEvents,
    aliasName: 'nights__id__night_events__night_id',
  );

  $$NightEventsTableProcessedTableManager get nightEventsRefs {
    final manager = $$NightEventsTableTableManager(
      $_db,
      $_db.nightEvents,
    ).filter((f) => f.nightId.id.sqlEquals($_itemColumn<String>('id')!));

    final cache = $_typedResult.readTableOrNull(_nightEventsRefsTable($_db));
    return ProcessedTableManager(
      manager.$state.copyWith(prefetchedData: cache),
    );
  }

  static MultiTypedResultKey<$MonsterAttacksTable, List<MonsterAttackRow>>
  _monsterAttacksRefsTable(_$AppDatabase db) => MultiTypedResultKey.fromTable(
    db.monsterAttacks,
    aliasName: 'nights__id__monster_attacks__night_id',
  );

  $$MonsterAttacksTableProcessedTableManager get monsterAttacksRefs {
    final manager = $$MonsterAttacksTableTableManager(
      $_db,
      $_db.monsterAttacks,
    ).filter((f) => f.nightId.id.sqlEquals($_itemColumn<String>('id')!));

    final cache = $_typedResult.readTableOrNull(_monsterAttacksRefsTable($_db));
    return ProcessedTableManager(
      manager.$state.copyWith(prefetchedData: cache),
    );
  }

  static MultiTypedResultKey<$NightResultsTable, List<NightResultRow>>
  _nightResultsRefsTable(_$AppDatabase db) => MultiTypedResultKey.fromTable(
    db.nightResults,
    aliasName: 'nights__id__night_results__night_id',
  );

  $$NightResultsTableProcessedTableManager get nightResultsRefs {
    final manager = $$NightResultsTableTableManager(
      $_db,
      $_db.nightResults,
    ).filter((f) => f.nightId.id.sqlEquals($_itemColumn<String>('id')!));

    final cache = $_typedResult.readTableOrNull(_nightResultsRefsTable($_db));
    return ProcessedTableManager(
      manager.$state.copyWith(prefetchedData: cache),
    );
  }
}

class $$NightsTableFilterComposer
    extends Composer<_$AppDatabase, $NightsTable> {
  $$NightsTableFilterComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  ColumnFilters<String> get id => $composableBuilder(
    column: $table.id,
    builder: (column) => ColumnFilters(column),
  );

  ColumnWithTypeConverterFilters<LocalDate, LocalDate, String> get date =>
      $composableBuilder(
        column: $table.date,
        builder: (column) => ColumnWithTypeConverterFilters(column),
      );

  ColumnWithTypeConverterFilters<DateTime, DateTime, int> get bedtime =>
      $composableBuilder(
        column: $table.bedtime,
        builder: (column) => ColumnWithTypeConverterFilters(column),
      );

  ColumnWithTypeConverterFilters<DateTime, DateTime, int> get wakeTime =>
      $composableBuilder(
        column: $table.wakeTime,
        builder: (column) => ColumnWithTypeConverterFilters(column),
      );

  ColumnWithTypeConverterFilters<Duration, Duration, int> get bedtimeOffset =>
      $composableBuilder(
        column: $table.bedtimeOffset,
        builder: (column) => ColumnWithTypeConverterFilters(column),
      );

  ColumnWithTypeConverterFilters<Duration, Duration, int> get wakeOffset =>
      $composableBuilder(
        column: $table.wakeOffset,
        builder: (column) => ColumnWithTypeConverterFilters(column),
      );

  Expression<bool> openStretchesRefs(
    Expression<bool> Function($$OpenStretchesTableFilterComposer f) f,
  ) {
    final $$OpenStretchesTableFilterComposer composer = $composerBuilder(
      composer: this,
      getCurrentColumn: (t) => t.id,
      referencedTable: $db.openStretches,
      getReferencedColumn: (t) => t.nightId,
      builder:
          (
            joinBuilder, {
            $addJoinBuilderToRootComposer,
            $removeJoinBuilderFromRootComposer,
          }) => $$OpenStretchesTableFilterComposer(
            $db: $db,
            $table: $db.openStretches,
            $addJoinBuilderToRootComposer: $addJoinBuilderToRootComposer,
            joinBuilder: joinBuilder,
            $removeJoinBuilderFromRootComposer:
                $removeJoinBuilderFromRootComposer,
          ),
    );
    return f(composer);
  }

  Expression<bool> nightEventsRefs(
    Expression<bool> Function($$NightEventsTableFilterComposer f) f,
  ) {
    final $$NightEventsTableFilterComposer composer = $composerBuilder(
      composer: this,
      getCurrentColumn: (t) => t.id,
      referencedTable: $db.nightEvents,
      getReferencedColumn: (t) => t.nightId,
      builder:
          (
            joinBuilder, {
            $addJoinBuilderToRootComposer,
            $removeJoinBuilderFromRootComposer,
          }) => $$NightEventsTableFilterComposer(
            $db: $db,
            $table: $db.nightEvents,
            $addJoinBuilderToRootComposer: $addJoinBuilderToRootComposer,
            joinBuilder: joinBuilder,
            $removeJoinBuilderFromRootComposer:
                $removeJoinBuilderFromRootComposer,
          ),
    );
    return f(composer);
  }

  Expression<bool> monsterAttacksRefs(
    Expression<bool> Function($$MonsterAttacksTableFilterComposer f) f,
  ) {
    final $$MonsterAttacksTableFilterComposer composer = $composerBuilder(
      composer: this,
      getCurrentColumn: (t) => t.id,
      referencedTable: $db.monsterAttacks,
      getReferencedColumn: (t) => t.nightId,
      builder:
          (
            joinBuilder, {
            $addJoinBuilderToRootComposer,
            $removeJoinBuilderFromRootComposer,
          }) => $$MonsterAttacksTableFilterComposer(
            $db: $db,
            $table: $db.monsterAttacks,
            $addJoinBuilderToRootComposer: $addJoinBuilderToRootComposer,
            joinBuilder: joinBuilder,
            $removeJoinBuilderFromRootComposer:
                $removeJoinBuilderFromRootComposer,
          ),
    );
    return f(composer);
  }

  Expression<bool> nightResultsRefs(
    Expression<bool> Function($$NightResultsTableFilterComposer f) f,
  ) {
    final $$NightResultsTableFilterComposer composer = $composerBuilder(
      composer: this,
      getCurrentColumn: (t) => t.id,
      referencedTable: $db.nightResults,
      getReferencedColumn: (t) => t.nightId,
      builder:
          (
            joinBuilder, {
            $addJoinBuilderToRootComposer,
            $removeJoinBuilderFromRootComposer,
          }) => $$NightResultsTableFilterComposer(
            $db: $db,
            $table: $db.nightResults,
            $addJoinBuilderToRootComposer: $addJoinBuilderToRootComposer,
            joinBuilder: joinBuilder,
            $removeJoinBuilderFromRootComposer:
                $removeJoinBuilderFromRootComposer,
          ),
    );
    return f(composer);
  }
}

class $$NightsTableOrderingComposer
    extends Composer<_$AppDatabase, $NightsTable> {
  $$NightsTableOrderingComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  ColumnOrderings<String> get id => $composableBuilder(
    column: $table.id,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get date => $composableBuilder(
    column: $table.date,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<int> get bedtime => $composableBuilder(
    column: $table.bedtime,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<int> get wakeTime => $composableBuilder(
    column: $table.wakeTime,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<int> get bedtimeOffset => $composableBuilder(
    column: $table.bedtimeOffset,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<int> get wakeOffset => $composableBuilder(
    column: $table.wakeOffset,
    builder: (column) => ColumnOrderings(column),
  );
}

class $$NightsTableAnnotationComposer
    extends Composer<_$AppDatabase, $NightsTable> {
  $$NightsTableAnnotationComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  GeneratedColumn<String> get id =>
      $composableBuilder(column: $table.id, builder: (column) => column);

  GeneratedColumnWithTypeConverter<LocalDate, String> get date =>
      $composableBuilder(column: $table.date, builder: (column) => column);

  GeneratedColumnWithTypeConverter<DateTime, int> get bedtime =>
      $composableBuilder(column: $table.bedtime, builder: (column) => column);

  GeneratedColumnWithTypeConverter<DateTime, int> get wakeTime =>
      $composableBuilder(column: $table.wakeTime, builder: (column) => column);

  GeneratedColumnWithTypeConverter<Duration, int> get bedtimeOffset =>
      $composableBuilder(
        column: $table.bedtimeOffset,
        builder: (column) => column,
      );

  GeneratedColumnWithTypeConverter<Duration, int> get wakeOffset =>
      $composableBuilder(
        column: $table.wakeOffset,
        builder: (column) => column,
      );

  Expression<T> openStretchesRefs<T extends Object>(
    Expression<T> Function($$OpenStretchesTableAnnotationComposer a) f,
  ) {
    final $$OpenStretchesTableAnnotationComposer composer = $composerBuilder(
      composer: this,
      getCurrentColumn: (t) => t.id,
      referencedTable: $db.openStretches,
      getReferencedColumn: (t) => t.nightId,
      builder:
          (
            joinBuilder, {
            $addJoinBuilderToRootComposer,
            $removeJoinBuilderFromRootComposer,
          }) => $$OpenStretchesTableAnnotationComposer(
            $db: $db,
            $table: $db.openStretches,
            $addJoinBuilderToRootComposer: $addJoinBuilderToRootComposer,
            joinBuilder: joinBuilder,
            $removeJoinBuilderFromRootComposer:
                $removeJoinBuilderFromRootComposer,
          ),
    );
    return f(composer);
  }

  Expression<T> nightEventsRefs<T extends Object>(
    Expression<T> Function($$NightEventsTableAnnotationComposer a) f,
  ) {
    final $$NightEventsTableAnnotationComposer composer = $composerBuilder(
      composer: this,
      getCurrentColumn: (t) => t.id,
      referencedTable: $db.nightEvents,
      getReferencedColumn: (t) => t.nightId,
      builder:
          (
            joinBuilder, {
            $addJoinBuilderToRootComposer,
            $removeJoinBuilderFromRootComposer,
          }) => $$NightEventsTableAnnotationComposer(
            $db: $db,
            $table: $db.nightEvents,
            $addJoinBuilderToRootComposer: $addJoinBuilderToRootComposer,
            joinBuilder: joinBuilder,
            $removeJoinBuilderFromRootComposer:
                $removeJoinBuilderFromRootComposer,
          ),
    );
    return f(composer);
  }

  Expression<T> monsterAttacksRefs<T extends Object>(
    Expression<T> Function($$MonsterAttacksTableAnnotationComposer a) f,
  ) {
    final $$MonsterAttacksTableAnnotationComposer composer = $composerBuilder(
      composer: this,
      getCurrentColumn: (t) => t.id,
      referencedTable: $db.monsterAttacks,
      getReferencedColumn: (t) => t.nightId,
      builder:
          (
            joinBuilder, {
            $addJoinBuilderToRootComposer,
            $removeJoinBuilderFromRootComposer,
          }) => $$MonsterAttacksTableAnnotationComposer(
            $db: $db,
            $table: $db.monsterAttacks,
            $addJoinBuilderToRootComposer: $addJoinBuilderToRootComposer,
            joinBuilder: joinBuilder,
            $removeJoinBuilderFromRootComposer:
                $removeJoinBuilderFromRootComposer,
          ),
    );
    return f(composer);
  }

  Expression<T> nightResultsRefs<T extends Object>(
    Expression<T> Function($$NightResultsTableAnnotationComposer a) f,
  ) {
    final $$NightResultsTableAnnotationComposer composer = $composerBuilder(
      composer: this,
      getCurrentColumn: (t) => t.id,
      referencedTable: $db.nightResults,
      getReferencedColumn: (t) => t.nightId,
      builder:
          (
            joinBuilder, {
            $addJoinBuilderToRootComposer,
            $removeJoinBuilderFromRootComposer,
          }) => $$NightResultsTableAnnotationComposer(
            $db: $db,
            $table: $db.nightResults,
            $addJoinBuilderToRootComposer: $addJoinBuilderToRootComposer,
            joinBuilder: joinBuilder,
            $removeJoinBuilderFromRootComposer:
                $removeJoinBuilderFromRootComposer,
          ),
    );
    return f(composer);
  }
}

class $$NightsTableTableManager
    extends
        RootTableManager<
          _$AppDatabase,
          $NightsTable,
          NightRow,
          $$NightsTableFilterComposer,
          $$NightsTableOrderingComposer,
          $$NightsTableAnnotationComposer,
          $$NightsTableCreateCompanionBuilder,
          $$NightsTableUpdateCompanionBuilder,
          (NightRow, $$NightsTableReferences),
          NightRow,
          PrefetchHooks Function({
            bool openStretchesRefs,
            bool nightEventsRefs,
            bool monsterAttacksRefs,
            bool nightResultsRefs,
          })
        > {
  $$NightsTableTableManager(_$AppDatabase db, $NightsTable table)
    : super(
        TableManagerState(
          db: db,
          table: table,
          createFilteringComposer: () =>
              $$NightsTableFilterComposer($db: db, $table: table),
          createOrderingComposer: () =>
              $$NightsTableOrderingComposer($db: db, $table: table),
          createComputedFieldComposer: () =>
              $$NightsTableAnnotationComposer($db: db, $table: table),
          updateCompanionCallback:
              ({
                Value<String> id = const Value.absent(),
                Value<LocalDate> date = const Value.absent(),
                Value<DateTime> bedtime = const Value.absent(),
                Value<DateTime> wakeTime = const Value.absent(),
                Value<Duration> bedtimeOffset = const Value.absent(),
                Value<Duration> wakeOffset = const Value.absent(),
                Value<int> rowid = const Value.absent(),
              }) => NightsCompanion(
                id: id,
                date: date,
                bedtime: bedtime,
                wakeTime: wakeTime,
                bedtimeOffset: bedtimeOffset,
                wakeOffset: wakeOffset,
                rowid: rowid,
              ),
          createCompanionCallback:
              ({
                required String id,
                required LocalDate date,
                required DateTime bedtime,
                required DateTime wakeTime,
                required Duration bedtimeOffset,
                required Duration wakeOffset,
                Value<int> rowid = const Value.absent(),
              }) => NightsCompanion.insert(
                id: id,
                date: date,
                bedtime: bedtime,
                wakeTime: wakeTime,
                bedtimeOffset: bedtimeOffset,
                wakeOffset: wakeOffset,
                rowid: rowid,
              ),
          withReferenceMapper: (p0) => p0
              .map(
                (e) => (
                  e.readTable<$NightsTable, NightRow>(table),
                  $$NightsTableReferences(db, table, e),
                ),
              )
              .toList(),
          prefetchHooksCallback:
              ({
                openStretchesRefs = false,
                nightEventsRefs = false,
                monsterAttacksRefs = false,
                nightResultsRefs = false,
              }) {
                return PrefetchHooks(
                  db: db,
                  explicitlyWatchedTables: [
                    if (openStretchesRefs) db.openStretches,
                    if (nightEventsRefs) db.nightEvents,
                    if (monsterAttacksRefs) db.monsterAttacks,
                    if (nightResultsRefs) db.nightResults,
                  ],
                  addJoins: null,
                  getPrefetchedDataCallback: (items) async {
                    return [
                      if (openStretchesRefs)
                        await $_getPrefetchedDataByColumns<
                          NightRow,
                          $NightsTable,
                          OpenStretchRow,
                          $OpenStretchesTable
                        >(
                          currentTable: table,
                          referencedTable: $$NightsTableReferences
                              ._openStretchesRefsTable(db),
                          managerFromTypedResult: (p0) =>
                              $$NightsTableReferences(
                                db,
                                table,
                                p0,
                              ).openStretchesRefs,
                          currentColumn: 'id',
                          referencedColumn: 'night_id',
                          typedResults: items,
                        ),
                      if (nightEventsRefs)
                        await $_getPrefetchedDataByColumns<
                          NightRow,
                          $NightsTable,
                          NightEventRow,
                          $NightEventsTable
                        >(
                          currentTable: table,
                          referencedTable: $$NightsTableReferences
                              ._nightEventsRefsTable(db),
                          managerFromTypedResult: (p0) =>
                              $$NightsTableReferences(
                                db,
                                table,
                                p0,
                              ).nightEventsRefs,
                          currentColumn: 'id',
                          referencedColumn: 'night_id',
                          typedResults: items,
                        ),
                      if (monsterAttacksRefs)
                        await $_getPrefetchedDataByColumns<
                          NightRow,
                          $NightsTable,
                          MonsterAttackRow,
                          $MonsterAttacksTable
                        >(
                          currentTable: table,
                          referencedTable: $$NightsTableReferences
                              ._monsterAttacksRefsTable(db),
                          managerFromTypedResult: (p0) =>
                              $$NightsTableReferences(
                                db,
                                table,
                                p0,
                              ).monsterAttacksRefs,
                          currentColumn: 'id',
                          referencedColumn: 'night_id',
                          typedResults: items,
                        ),
                      if (nightResultsRefs)
                        await $_getPrefetchedDataByColumns<
                          NightRow,
                          $NightsTable,
                          NightResultRow,
                          $NightResultsTable
                        >(
                          currentTable: table,
                          referencedTable: $$NightsTableReferences
                              ._nightResultsRefsTable(db),
                          managerFromTypedResult: (p0) =>
                              $$NightsTableReferences(
                                db,
                                table,
                                p0,
                              ).nightResultsRefs,
                          currentColumn: 'id',
                          referencedColumn: 'night_id',
                          typedResults: items,
                        ),
                    ];
                  },
                );
              },
        ),
      );
}

typedef $$NightsTableProcessedTableManager =
    ProcessedTableManager<
      _$AppDatabase,
      $NightsTable,
      NightRow,
      $$NightsTableFilterComposer,
      $$NightsTableOrderingComposer,
      $$NightsTableAnnotationComposer,
      $$NightsTableCreateCompanionBuilder,
      $$NightsTableUpdateCompanionBuilder,
      (NightRow, $$NightsTableReferences),
      NightRow,
      PrefetchHooks Function({
        bool openStretchesRefs,
        bool nightEventsRefs,
        bool monsterAttacksRefs,
        bool nightResultsRefs,
      })
    >;
typedef $$OpenStretchesTableCreateCompanionBuilder =
    OpenStretchesCompanion Function({
      required String nightId,
      required int position,
      required DateTime openedAt,
      Value<DateTime?> closedAt,
      Value<int> rowid,
    });
typedef $$OpenStretchesTableUpdateCompanionBuilder =
    OpenStretchesCompanion Function({
      Value<String> nightId,
      Value<int> position,
      Value<DateTime> openedAt,
      Value<DateTime?> closedAt,
      Value<int> rowid,
    });

final class $$OpenStretchesTableReferences
    extends BaseReferences<_$AppDatabase, $OpenStretchesTable, OpenStretchRow> {
  $$OpenStretchesTableReferences(
    super.$_db,
    super.$_table,
    super.$_typedResult,
  );

  static $NightsTable _nightIdTable(_$AppDatabase db) =>
      db.nights.createAlias('open_stretches__night_id__nights__id');

  $$NightsTableProcessedTableManager get nightId {
    final $_column = $_itemColumn<String>('night_id')!;

    final manager = $$NightsTableTableManager(
      $_db,
      $_db.nights,
    ).filter((f) => f.id.sqlEquals($_column));
    final item = $_typedResult.readTableOrNull(_nightIdTable($_db));
    if (item == null) return manager;
    return ProcessedTableManager(
      manager.$state.copyWith(prefetchedData: [item]),
    );
  }
}

class $$OpenStretchesTableFilterComposer
    extends Composer<_$AppDatabase, $OpenStretchesTable> {
  $$OpenStretchesTableFilterComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  ColumnFilters<int> get position => $composableBuilder(
    column: $table.position,
    builder: (column) => ColumnFilters(column),
  );

  ColumnWithTypeConverterFilters<DateTime, DateTime, int> get openedAt =>
      $composableBuilder(
        column: $table.openedAt,
        builder: (column) => ColumnWithTypeConverterFilters(column),
      );

  ColumnWithTypeConverterFilters<DateTime?, DateTime, int> get closedAt =>
      $composableBuilder(
        column: $table.closedAt,
        builder: (column) => ColumnWithTypeConverterFilters(column),
      );

  $$NightsTableFilterComposer get nightId {
    final $$NightsTableFilterComposer composer = $composerBuilder(
      composer: this,
      getCurrentColumn: (t) => t.nightId,
      referencedTable: $db.nights,
      getReferencedColumn: (t) => t.id,
      builder:
          (
            joinBuilder, {
            $addJoinBuilderToRootComposer,
            $removeJoinBuilderFromRootComposer,
          }) => $$NightsTableFilterComposer(
            $db: $db,
            $table: $db.nights,
            $addJoinBuilderToRootComposer: $addJoinBuilderToRootComposer,
            joinBuilder: joinBuilder,
            $removeJoinBuilderFromRootComposer:
                $removeJoinBuilderFromRootComposer,
          ),
    );
    return composer;
  }
}

class $$OpenStretchesTableOrderingComposer
    extends Composer<_$AppDatabase, $OpenStretchesTable> {
  $$OpenStretchesTableOrderingComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  ColumnOrderings<int> get position => $composableBuilder(
    column: $table.position,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<int> get openedAt => $composableBuilder(
    column: $table.openedAt,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<int> get closedAt => $composableBuilder(
    column: $table.closedAt,
    builder: (column) => ColumnOrderings(column),
  );

  $$NightsTableOrderingComposer get nightId {
    final $$NightsTableOrderingComposer composer = $composerBuilder(
      composer: this,
      getCurrentColumn: (t) => t.nightId,
      referencedTable: $db.nights,
      getReferencedColumn: (t) => t.id,
      builder:
          (
            joinBuilder, {
            $addJoinBuilderToRootComposer,
            $removeJoinBuilderFromRootComposer,
          }) => $$NightsTableOrderingComposer(
            $db: $db,
            $table: $db.nights,
            $addJoinBuilderToRootComposer: $addJoinBuilderToRootComposer,
            joinBuilder: joinBuilder,
            $removeJoinBuilderFromRootComposer:
                $removeJoinBuilderFromRootComposer,
          ),
    );
    return composer;
  }
}

class $$OpenStretchesTableAnnotationComposer
    extends Composer<_$AppDatabase, $OpenStretchesTable> {
  $$OpenStretchesTableAnnotationComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  GeneratedColumn<int> get position =>
      $composableBuilder(column: $table.position, builder: (column) => column);

  GeneratedColumnWithTypeConverter<DateTime, int> get openedAt =>
      $composableBuilder(column: $table.openedAt, builder: (column) => column);

  GeneratedColumnWithTypeConverter<DateTime?, int> get closedAt =>
      $composableBuilder(column: $table.closedAt, builder: (column) => column);

  $$NightsTableAnnotationComposer get nightId {
    final $$NightsTableAnnotationComposer composer = $composerBuilder(
      composer: this,
      getCurrentColumn: (t) => t.nightId,
      referencedTable: $db.nights,
      getReferencedColumn: (t) => t.id,
      builder:
          (
            joinBuilder, {
            $addJoinBuilderToRootComposer,
            $removeJoinBuilderFromRootComposer,
          }) => $$NightsTableAnnotationComposer(
            $db: $db,
            $table: $db.nights,
            $addJoinBuilderToRootComposer: $addJoinBuilderToRootComposer,
            joinBuilder: joinBuilder,
            $removeJoinBuilderFromRootComposer:
                $removeJoinBuilderFromRootComposer,
          ),
    );
    return composer;
  }
}

class $$OpenStretchesTableTableManager
    extends
        RootTableManager<
          _$AppDatabase,
          $OpenStretchesTable,
          OpenStretchRow,
          $$OpenStretchesTableFilterComposer,
          $$OpenStretchesTableOrderingComposer,
          $$OpenStretchesTableAnnotationComposer,
          $$OpenStretchesTableCreateCompanionBuilder,
          $$OpenStretchesTableUpdateCompanionBuilder,
          (OpenStretchRow, $$OpenStretchesTableReferences),
          OpenStretchRow,
          PrefetchHooks Function({bool nightId})
        > {
  $$OpenStretchesTableTableManager(_$AppDatabase db, $OpenStretchesTable table)
    : super(
        TableManagerState(
          db: db,
          table: table,
          createFilteringComposer: () =>
              $$OpenStretchesTableFilterComposer($db: db, $table: table),
          createOrderingComposer: () =>
              $$OpenStretchesTableOrderingComposer($db: db, $table: table),
          createComputedFieldComposer: () =>
              $$OpenStretchesTableAnnotationComposer($db: db, $table: table),
          updateCompanionCallback:
              ({
                Value<String> nightId = const Value.absent(),
                Value<int> position = const Value.absent(),
                Value<DateTime> openedAt = const Value.absent(),
                Value<DateTime?> closedAt = const Value.absent(),
                Value<int> rowid = const Value.absent(),
              }) => OpenStretchesCompanion(
                nightId: nightId,
                position: position,
                openedAt: openedAt,
                closedAt: closedAt,
                rowid: rowid,
              ),
          createCompanionCallback:
              ({
                required String nightId,
                required int position,
                required DateTime openedAt,
                Value<DateTime?> closedAt = const Value.absent(),
                Value<int> rowid = const Value.absent(),
              }) => OpenStretchesCompanion.insert(
                nightId: nightId,
                position: position,
                openedAt: openedAt,
                closedAt: closedAt,
                rowid: rowid,
              ),
          withReferenceMapper: (p0) => p0
              .map(
                (e) => (
                  e.readTable<$OpenStretchesTable, OpenStretchRow>(table),
                  $$OpenStretchesTableReferences(db, table, e),
                ),
              )
              .toList(),
          prefetchHooksCallback: ({nightId = false}) {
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
                    if (nightId) {
                      state = state.withJoin(
                        currentTable: table,
                        currentColumn: table.nightId,
                        referencedTable: $$OpenStretchesTableReferences
                            ._nightIdTable(db),
                        referencedColumn: $$OpenStretchesTableReferences
                            ._nightIdTable(db)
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

typedef $$OpenStretchesTableProcessedTableManager =
    ProcessedTableManager<
      _$AppDatabase,
      $OpenStretchesTable,
      OpenStretchRow,
      $$OpenStretchesTableFilterComposer,
      $$OpenStretchesTableOrderingComposer,
      $$OpenStretchesTableAnnotationComposer,
      $$OpenStretchesTableCreateCompanionBuilder,
      $$OpenStretchesTableUpdateCompanionBuilder,
      (OpenStretchRow, $$OpenStretchesTableReferences),
      OpenStretchRow,
      PrefetchHooks Function({bool nightId})
    >;
typedef $$NightEventsTableCreateCompanionBuilder =
    NightEventsCompanion Function({
      required String nightId,
      required int position,
      required NightEventKind kind,
      required DateTime at,
      Value<int> rowid,
    });
typedef $$NightEventsTableUpdateCompanionBuilder =
    NightEventsCompanion Function({
      Value<String> nightId,
      Value<int> position,
      Value<NightEventKind> kind,
      Value<DateTime> at,
      Value<int> rowid,
    });

final class $$NightEventsTableReferences
    extends BaseReferences<_$AppDatabase, $NightEventsTable, NightEventRow> {
  $$NightEventsTableReferences(super.$_db, super.$_table, super.$_typedResult);

  static $NightsTable _nightIdTable(_$AppDatabase db) =>
      db.nights.createAlias('night_events__night_id__nights__id');

  $$NightsTableProcessedTableManager get nightId {
    final $_column = $_itemColumn<String>('night_id')!;

    final manager = $$NightsTableTableManager(
      $_db,
      $_db.nights,
    ).filter((f) => f.id.sqlEquals($_column));
    final item = $_typedResult.readTableOrNull(_nightIdTable($_db));
    if (item == null) return manager;
    return ProcessedTableManager(
      manager.$state.copyWith(prefetchedData: [item]),
    );
  }
}

class $$NightEventsTableFilterComposer
    extends Composer<_$AppDatabase, $NightEventsTable> {
  $$NightEventsTableFilterComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  ColumnFilters<int> get position => $composableBuilder(
    column: $table.position,
    builder: (column) => ColumnFilters(column),
  );

  ColumnWithTypeConverterFilters<NightEventKind, NightEventKind, String>
  get kind => $composableBuilder(
    column: $table.kind,
    builder: (column) => ColumnWithTypeConverterFilters(column),
  );

  ColumnWithTypeConverterFilters<DateTime, DateTime, int> get at =>
      $composableBuilder(
        column: $table.at,
        builder: (column) => ColumnWithTypeConverterFilters(column),
      );

  $$NightsTableFilterComposer get nightId {
    final $$NightsTableFilterComposer composer = $composerBuilder(
      composer: this,
      getCurrentColumn: (t) => t.nightId,
      referencedTable: $db.nights,
      getReferencedColumn: (t) => t.id,
      builder:
          (
            joinBuilder, {
            $addJoinBuilderToRootComposer,
            $removeJoinBuilderFromRootComposer,
          }) => $$NightsTableFilterComposer(
            $db: $db,
            $table: $db.nights,
            $addJoinBuilderToRootComposer: $addJoinBuilderToRootComposer,
            joinBuilder: joinBuilder,
            $removeJoinBuilderFromRootComposer:
                $removeJoinBuilderFromRootComposer,
          ),
    );
    return composer;
  }
}

class $$NightEventsTableOrderingComposer
    extends Composer<_$AppDatabase, $NightEventsTable> {
  $$NightEventsTableOrderingComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  ColumnOrderings<int> get position => $composableBuilder(
    column: $table.position,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get kind => $composableBuilder(
    column: $table.kind,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<int> get at => $composableBuilder(
    column: $table.at,
    builder: (column) => ColumnOrderings(column),
  );

  $$NightsTableOrderingComposer get nightId {
    final $$NightsTableOrderingComposer composer = $composerBuilder(
      composer: this,
      getCurrentColumn: (t) => t.nightId,
      referencedTable: $db.nights,
      getReferencedColumn: (t) => t.id,
      builder:
          (
            joinBuilder, {
            $addJoinBuilderToRootComposer,
            $removeJoinBuilderFromRootComposer,
          }) => $$NightsTableOrderingComposer(
            $db: $db,
            $table: $db.nights,
            $addJoinBuilderToRootComposer: $addJoinBuilderToRootComposer,
            joinBuilder: joinBuilder,
            $removeJoinBuilderFromRootComposer:
                $removeJoinBuilderFromRootComposer,
          ),
    );
    return composer;
  }
}

class $$NightEventsTableAnnotationComposer
    extends Composer<_$AppDatabase, $NightEventsTable> {
  $$NightEventsTableAnnotationComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  GeneratedColumn<int> get position =>
      $composableBuilder(column: $table.position, builder: (column) => column);

  GeneratedColumnWithTypeConverter<NightEventKind, String> get kind =>
      $composableBuilder(column: $table.kind, builder: (column) => column);

  GeneratedColumnWithTypeConverter<DateTime, int> get at =>
      $composableBuilder(column: $table.at, builder: (column) => column);

  $$NightsTableAnnotationComposer get nightId {
    final $$NightsTableAnnotationComposer composer = $composerBuilder(
      composer: this,
      getCurrentColumn: (t) => t.nightId,
      referencedTable: $db.nights,
      getReferencedColumn: (t) => t.id,
      builder:
          (
            joinBuilder, {
            $addJoinBuilderToRootComposer,
            $removeJoinBuilderFromRootComposer,
          }) => $$NightsTableAnnotationComposer(
            $db: $db,
            $table: $db.nights,
            $addJoinBuilderToRootComposer: $addJoinBuilderToRootComposer,
            joinBuilder: joinBuilder,
            $removeJoinBuilderFromRootComposer:
                $removeJoinBuilderFromRootComposer,
          ),
    );
    return composer;
  }
}

class $$NightEventsTableTableManager
    extends
        RootTableManager<
          _$AppDatabase,
          $NightEventsTable,
          NightEventRow,
          $$NightEventsTableFilterComposer,
          $$NightEventsTableOrderingComposer,
          $$NightEventsTableAnnotationComposer,
          $$NightEventsTableCreateCompanionBuilder,
          $$NightEventsTableUpdateCompanionBuilder,
          (NightEventRow, $$NightEventsTableReferences),
          NightEventRow,
          PrefetchHooks Function({bool nightId})
        > {
  $$NightEventsTableTableManager(_$AppDatabase db, $NightEventsTable table)
    : super(
        TableManagerState(
          db: db,
          table: table,
          createFilteringComposer: () =>
              $$NightEventsTableFilterComposer($db: db, $table: table),
          createOrderingComposer: () =>
              $$NightEventsTableOrderingComposer($db: db, $table: table),
          createComputedFieldComposer: () =>
              $$NightEventsTableAnnotationComposer($db: db, $table: table),
          updateCompanionCallback:
              ({
                Value<String> nightId = const Value.absent(),
                Value<int> position = const Value.absent(),
                Value<NightEventKind> kind = const Value.absent(),
                Value<DateTime> at = const Value.absent(),
                Value<int> rowid = const Value.absent(),
              }) => NightEventsCompanion(
                nightId: nightId,
                position: position,
                kind: kind,
                at: at,
                rowid: rowid,
              ),
          createCompanionCallback:
              ({
                required String nightId,
                required int position,
                required NightEventKind kind,
                required DateTime at,
                Value<int> rowid = const Value.absent(),
              }) => NightEventsCompanion.insert(
                nightId: nightId,
                position: position,
                kind: kind,
                at: at,
                rowid: rowid,
              ),
          withReferenceMapper: (p0) => p0
              .map(
                (e) => (
                  e.readTable<$NightEventsTable, NightEventRow>(table),
                  $$NightEventsTableReferences(db, table, e),
                ),
              )
              .toList(),
          prefetchHooksCallback: ({nightId = false}) {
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
                    if (nightId) {
                      state = state.withJoin(
                        currentTable: table,
                        currentColumn: table.nightId,
                        referencedTable: $$NightEventsTableReferences
                            ._nightIdTable(db),
                        referencedColumn: $$NightEventsTableReferences
                            ._nightIdTable(db)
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

typedef $$NightEventsTableProcessedTableManager =
    ProcessedTableManager<
      _$AppDatabase,
      $NightEventsTable,
      NightEventRow,
      $$NightEventsTableFilterComposer,
      $$NightEventsTableOrderingComposer,
      $$NightEventsTableAnnotationComposer,
      $$NightEventsTableCreateCompanionBuilder,
      $$NightEventsTableUpdateCompanionBuilder,
      (NightEventRow, $$NightEventsTableReferences),
      NightEventRow,
      PrefetchHooks Function({bool nightId})
    >;
typedef $$MonsterAttacksTableCreateCompanionBuilder =
    MonsterAttacksCompanion Function({
      required String nightId,
      required int position,
      required MonsterKind monster,
      required AreaId area,
      required int damage,
      Value<int> rowid,
    });
typedef $$MonsterAttacksTableUpdateCompanionBuilder =
    MonsterAttacksCompanion Function({
      Value<String> nightId,
      Value<int> position,
      Value<MonsterKind> monster,
      Value<AreaId> area,
      Value<int> damage,
      Value<int> rowid,
    });

final class $$MonsterAttacksTableReferences
    extends
        BaseReferences<_$AppDatabase, $MonsterAttacksTable, MonsterAttackRow> {
  $$MonsterAttacksTableReferences(
    super.$_db,
    super.$_table,
    super.$_typedResult,
  );

  static $NightsTable _nightIdTable(_$AppDatabase db) =>
      db.nights.createAlias('monster_attacks__night_id__nights__id');

  $$NightsTableProcessedTableManager get nightId {
    final $_column = $_itemColumn<String>('night_id')!;

    final manager = $$NightsTableTableManager(
      $_db,
      $_db.nights,
    ).filter((f) => f.id.sqlEquals($_column));
    final item = $_typedResult.readTableOrNull(_nightIdTable($_db));
    if (item == null) return manager;
    return ProcessedTableManager(
      manager.$state.copyWith(prefetchedData: [item]),
    );
  }
}

class $$MonsterAttacksTableFilterComposer
    extends Composer<_$AppDatabase, $MonsterAttacksTable> {
  $$MonsterAttacksTableFilterComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  ColumnFilters<int> get position => $composableBuilder(
    column: $table.position,
    builder: (column) => ColumnFilters(column),
  );

  ColumnWithTypeConverterFilters<MonsterKind, MonsterKind, String>
  get monster => $composableBuilder(
    column: $table.monster,
    builder: (column) => ColumnWithTypeConverterFilters(column),
  );

  ColumnWithTypeConverterFilters<AreaId, AreaId, String> get area =>
      $composableBuilder(
        column: $table.area,
        builder: (column) => ColumnWithTypeConverterFilters(column),
      );

  ColumnFilters<int> get damage => $composableBuilder(
    column: $table.damage,
    builder: (column) => ColumnFilters(column),
  );

  $$NightsTableFilterComposer get nightId {
    final $$NightsTableFilterComposer composer = $composerBuilder(
      composer: this,
      getCurrentColumn: (t) => t.nightId,
      referencedTable: $db.nights,
      getReferencedColumn: (t) => t.id,
      builder:
          (
            joinBuilder, {
            $addJoinBuilderToRootComposer,
            $removeJoinBuilderFromRootComposer,
          }) => $$NightsTableFilterComposer(
            $db: $db,
            $table: $db.nights,
            $addJoinBuilderToRootComposer: $addJoinBuilderToRootComposer,
            joinBuilder: joinBuilder,
            $removeJoinBuilderFromRootComposer:
                $removeJoinBuilderFromRootComposer,
          ),
    );
    return composer;
  }
}

class $$MonsterAttacksTableOrderingComposer
    extends Composer<_$AppDatabase, $MonsterAttacksTable> {
  $$MonsterAttacksTableOrderingComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  ColumnOrderings<int> get position => $composableBuilder(
    column: $table.position,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get monster => $composableBuilder(
    column: $table.monster,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get area => $composableBuilder(
    column: $table.area,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<int> get damage => $composableBuilder(
    column: $table.damage,
    builder: (column) => ColumnOrderings(column),
  );

  $$NightsTableOrderingComposer get nightId {
    final $$NightsTableOrderingComposer composer = $composerBuilder(
      composer: this,
      getCurrentColumn: (t) => t.nightId,
      referencedTable: $db.nights,
      getReferencedColumn: (t) => t.id,
      builder:
          (
            joinBuilder, {
            $addJoinBuilderToRootComposer,
            $removeJoinBuilderFromRootComposer,
          }) => $$NightsTableOrderingComposer(
            $db: $db,
            $table: $db.nights,
            $addJoinBuilderToRootComposer: $addJoinBuilderToRootComposer,
            joinBuilder: joinBuilder,
            $removeJoinBuilderFromRootComposer:
                $removeJoinBuilderFromRootComposer,
          ),
    );
    return composer;
  }
}

class $$MonsterAttacksTableAnnotationComposer
    extends Composer<_$AppDatabase, $MonsterAttacksTable> {
  $$MonsterAttacksTableAnnotationComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  GeneratedColumn<int> get position =>
      $composableBuilder(column: $table.position, builder: (column) => column);

  GeneratedColumnWithTypeConverter<MonsterKind, String> get monster =>
      $composableBuilder(column: $table.monster, builder: (column) => column);

  GeneratedColumnWithTypeConverter<AreaId, String> get area =>
      $composableBuilder(column: $table.area, builder: (column) => column);

  GeneratedColumn<int> get damage =>
      $composableBuilder(column: $table.damage, builder: (column) => column);

  $$NightsTableAnnotationComposer get nightId {
    final $$NightsTableAnnotationComposer composer = $composerBuilder(
      composer: this,
      getCurrentColumn: (t) => t.nightId,
      referencedTable: $db.nights,
      getReferencedColumn: (t) => t.id,
      builder:
          (
            joinBuilder, {
            $addJoinBuilderToRootComposer,
            $removeJoinBuilderFromRootComposer,
          }) => $$NightsTableAnnotationComposer(
            $db: $db,
            $table: $db.nights,
            $addJoinBuilderToRootComposer: $addJoinBuilderToRootComposer,
            joinBuilder: joinBuilder,
            $removeJoinBuilderFromRootComposer:
                $removeJoinBuilderFromRootComposer,
          ),
    );
    return composer;
  }
}

class $$MonsterAttacksTableTableManager
    extends
        RootTableManager<
          _$AppDatabase,
          $MonsterAttacksTable,
          MonsterAttackRow,
          $$MonsterAttacksTableFilterComposer,
          $$MonsterAttacksTableOrderingComposer,
          $$MonsterAttacksTableAnnotationComposer,
          $$MonsterAttacksTableCreateCompanionBuilder,
          $$MonsterAttacksTableUpdateCompanionBuilder,
          (MonsterAttackRow, $$MonsterAttacksTableReferences),
          MonsterAttackRow,
          PrefetchHooks Function({bool nightId})
        > {
  $$MonsterAttacksTableTableManager(
    _$AppDatabase db,
    $MonsterAttacksTable table,
  ) : super(
        TableManagerState(
          db: db,
          table: table,
          createFilteringComposer: () =>
              $$MonsterAttacksTableFilterComposer($db: db, $table: table),
          createOrderingComposer: () =>
              $$MonsterAttacksTableOrderingComposer($db: db, $table: table),
          createComputedFieldComposer: () =>
              $$MonsterAttacksTableAnnotationComposer($db: db, $table: table),
          updateCompanionCallback:
              ({
                Value<String> nightId = const Value.absent(),
                Value<int> position = const Value.absent(),
                Value<MonsterKind> monster = const Value.absent(),
                Value<AreaId> area = const Value.absent(),
                Value<int> damage = const Value.absent(),
                Value<int> rowid = const Value.absent(),
              }) => MonsterAttacksCompanion(
                nightId: nightId,
                position: position,
                monster: monster,
                area: area,
                damage: damage,
                rowid: rowid,
              ),
          createCompanionCallback:
              ({
                required String nightId,
                required int position,
                required MonsterKind monster,
                required AreaId area,
                required int damage,
                Value<int> rowid = const Value.absent(),
              }) => MonsterAttacksCompanion.insert(
                nightId: nightId,
                position: position,
                monster: monster,
                area: area,
                damage: damage,
                rowid: rowid,
              ),
          withReferenceMapper: (p0) => p0
              .map(
                (e) => (
                  e.readTable<$MonsterAttacksTable, MonsterAttackRow>(table),
                  $$MonsterAttacksTableReferences(db, table, e),
                ),
              )
              .toList(),
          prefetchHooksCallback: ({nightId = false}) {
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
                    if (nightId) {
                      state = state.withJoin(
                        currentTable: table,
                        currentColumn: table.nightId,
                        referencedTable: $$MonsterAttacksTableReferences
                            ._nightIdTable(db),
                        referencedColumn: $$MonsterAttacksTableReferences
                            ._nightIdTable(db)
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

typedef $$MonsterAttacksTableProcessedTableManager =
    ProcessedTableManager<
      _$AppDatabase,
      $MonsterAttacksTable,
      MonsterAttackRow,
      $$MonsterAttacksTableFilterComposer,
      $$MonsterAttacksTableOrderingComposer,
      $$MonsterAttacksTableAnnotationComposer,
      $$MonsterAttacksTableCreateCompanionBuilder,
      $$MonsterAttacksTableUpdateCompanionBuilder,
      (MonsterAttackRow, $$MonsterAttacksTableReferences),
      MonsterAttackRow,
      PrefetchHooks Function({bool nightId})
    >;
typedef $$NightResultsTableCreateCompanionBuilder =
    NightResultsCompanion Function({
      required String nightId,
      required int punctuality,
      required int sleep,
      required int calm,
      required int slips,
      required int total,
      required NightGrade grade,
      required int coins,
      required DateTime settledAt,
      Value<int> rowid,
    });
typedef $$NightResultsTableUpdateCompanionBuilder =
    NightResultsCompanion Function({
      Value<String> nightId,
      Value<int> punctuality,
      Value<int> sleep,
      Value<int> calm,
      Value<int> slips,
      Value<int> total,
      Value<NightGrade> grade,
      Value<int> coins,
      Value<DateTime> settledAt,
      Value<int> rowid,
    });

final class $$NightResultsTableReferences
    extends BaseReferences<_$AppDatabase, $NightResultsTable, NightResultRow> {
  $$NightResultsTableReferences(super.$_db, super.$_table, super.$_typedResult);

  static $NightsTable _nightIdTable(_$AppDatabase db) =>
      db.nights.createAlias('night_results__night_id__nights__id');

  $$NightsTableProcessedTableManager get nightId {
    final $_column = $_itemColumn<String>('night_id')!;

    final manager = $$NightsTableTableManager(
      $_db,
      $_db.nights,
    ).filter((f) => f.id.sqlEquals($_column));
    final item = $_typedResult.readTableOrNull(_nightIdTable($_db));
    if (item == null) return manager;
    return ProcessedTableManager(
      manager.$state.copyWith(prefetchedData: [item]),
    );
  }
}

class $$NightResultsTableFilterComposer
    extends Composer<_$AppDatabase, $NightResultsTable> {
  $$NightResultsTableFilterComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  ColumnFilters<int> get punctuality => $composableBuilder(
    column: $table.punctuality,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<int> get sleep => $composableBuilder(
    column: $table.sleep,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<int> get calm => $composableBuilder(
    column: $table.calm,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<int> get slips => $composableBuilder(
    column: $table.slips,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<int> get total => $composableBuilder(
    column: $table.total,
    builder: (column) => ColumnFilters(column),
  );

  ColumnWithTypeConverterFilters<NightGrade, NightGrade, String> get grade =>
      $composableBuilder(
        column: $table.grade,
        builder: (column) => ColumnWithTypeConverterFilters(column),
      );

  ColumnFilters<int> get coins => $composableBuilder(
    column: $table.coins,
    builder: (column) => ColumnFilters(column),
  );

  ColumnWithTypeConverterFilters<DateTime, DateTime, int> get settledAt =>
      $composableBuilder(
        column: $table.settledAt,
        builder: (column) => ColumnWithTypeConverterFilters(column),
      );

  $$NightsTableFilterComposer get nightId {
    final $$NightsTableFilterComposer composer = $composerBuilder(
      composer: this,
      getCurrentColumn: (t) => t.nightId,
      referencedTable: $db.nights,
      getReferencedColumn: (t) => t.id,
      builder:
          (
            joinBuilder, {
            $addJoinBuilderToRootComposer,
            $removeJoinBuilderFromRootComposer,
          }) => $$NightsTableFilterComposer(
            $db: $db,
            $table: $db.nights,
            $addJoinBuilderToRootComposer: $addJoinBuilderToRootComposer,
            joinBuilder: joinBuilder,
            $removeJoinBuilderFromRootComposer:
                $removeJoinBuilderFromRootComposer,
          ),
    );
    return composer;
  }
}

class $$NightResultsTableOrderingComposer
    extends Composer<_$AppDatabase, $NightResultsTable> {
  $$NightResultsTableOrderingComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  ColumnOrderings<int> get punctuality => $composableBuilder(
    column: $table.punctuality,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<int> get sleep => $composableBuilder(
    column: $table.sleep,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<int> get calm => $composableBuilder(
    column: $table.calm,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<int> get slips => $composableBuilder(
    column: $table.slips,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<int> get total => $composableBuilder(
    column: $table.total,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get grade => $composableBuilder(
    column: $table.grade,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<int> get coins => $composableBuilder(
    column: $table.coins,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<int> get settledAt => $composableBuilder(
    column: $table.settledAt,
    builder: (column) => ColumnOrderings(column),
  );

  $$NightsTableOrderingComposer get nightId {
    final $$NightsTableOrderingComposer composer = $composerBuilder(
      composer: this,
      getCurrentColumn: (t) => t.nightId,
      referencedTable: $db.nights,
      getReferencedColumn: (t) => t.id,
      builder:
          (
            joinBuilder, {
            $addJoinBuilderToRootComposer,
            $removeJoinBuilderFromRootComposer,
          }) => $$NightsTableOrderingComposer(
            $db: $db,
            $table: $db.nights,
            $addJoinBuilderToRootComposer: $addJoinBuilderToRootComposer,
            joinBuilder: joinBuilder,
            $removeJoinBuilderFromRootComposer:
                $removeJoinBuilderFromRootComposer,
          ),
    );
    return composer;
  }
}

class $$NightResultsTableAnnotationComposer
    extends Composer<_$AppDatabase, $NightResultsTable> {
  $$NightResultsTableAnnotationComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  GeneratedColumn<int> get punctuality => $composableBuilder(
    column: $table.punctuality,
    builder: (column) => column,
  );

  GeneratedColumn<int> get sleep =>
      $composableBuilder(column: $table.sleep, builder: (column) => column);

  GeneratedColumn<int> get calm =>
      $composableBuilder(column: $table.calm, builder: (column) => column);

  GeneratedColumn<int> get slips =>
      $composableBuilder(column: $table.slips, builder: (column) => column);

  GeneratedColumn<int> get total =>
      $composableBuilder(column: $table.total, builder: (column) => column);

  GeneratedColumnWithTypeConverter<NightGrade, String> get grade =>
      $composableBuilder(column: $table.grade, builder: (column) => column);

  GeneratedColumn<int> get coins =>
      $composableBuilder(column: $table.coins, builder: (column) => column);

  GeneratedColumnWithTypeConverter<DateTime, int> get settledAt =>
      $composableBuilder(column: $table.settledAt, builder: (column) => column);

  $$NightsTableAnnotationComposer get nightId {
    final $$NightsTableAnnotationComposer composer = $composerBuilder(
      composer: this,
      getCurrentColumn: (t) => t.nightId,
      referencedTable: $db.nights,
      getReferencedColumn: (t) => t.id,
      builder:
          (
            joinBuilder, {
            $addJoinBuilderToRootComposer,
            $removeJoinBuilderFromRootComposer,
          }) => $$NightsTableAnnotationComposer(
            $db: $db,
            $table: $db.nights,
            $addJoinBuilderToRootComposer: $addJoinBuilderToRootComposer,
            joinBuilder: joinBuilder,
            $removeJoinBuilderFromRootComposer:
                $removeJoinBuilderFromRootComposer,
          ),
    );
    return composer;
  }
}

class $$NightResultsTableTableManager
    extends
        RootTableManager<
          _$AppDatabase,
          $NightResultsTable,
          NightResultRow,
          $$NightResultsTableFilterComposer,
          $$NightResultsTableOrderingComposer,
          $$NightResultsTableAnnotationComposer,
          $$NightResultsTableCreateCompanionBuilder,
          $$NightResultsTableUpdateCompanionBuilder,
          (NightResultRow, $$NightResultsTableReferences),
          NightResultRow,
          PrefetchHooks Function({bool nightId})
        > {
  $$NightResultsTableTableManager(_$AppDatabase db, $NightResultsTable table)
    : super(
        TableManagerState(
          db: db,
          table: table,
          createFilteringComposer: () =>
              $$NightResultsTableFilterComposer($db: db, $table: table),
          createOrderingComposer: () =>
              $$NightResultsTableOrderingComposer($db: db, $table: table),
          createComputedFieldComposer: () =>
              $$NightResultsTableAnnotationComposer($db: db, $table: table),
          updateCompanionCallback:
              ({
                Value<String> nightId = const Value.absent(),
                Value<int> punctuality = const Value.absent(),
                Value<int> sleep = const Value.absent(),
                Value<int> calm = const Value.absent(),
                Value<int> slips = const Value.absent(),
                Value<int> total = const Value.absent(),
                Value<NightGrade> grade = const Value.absent(),
                Value<int> coins = const Value.absent(),
                Value<DateTime> settledAt = const Value.absent(),
                Value<int> rowid = const Value.absent(),
              }) => NightResultsCompanion(
                nightId: nightId,
                punctuality: punctuality,
                sleep: sleep,
                calm: calm,
                slips: slips,
                total: total,
                grade: grade,
                coins: coins,
                settledAt: settledAt,
                rowid: rowid,
              ),
          createCompanionCallback:
              ({
                required String nightId,
                required int punctuality,
                required int sleep,
                required int calm,
                required int slips,
                required int total,
                required NightGrade grade,
                required int coins,
                required DateTime settledAt,
                Value<int> rowid = const Value.absent(),
              }) => NightResultsCompanion.insert(
                nightId: nightId,
                punctuality: punctuality,
                sleep: sleep,
                calm: calm,
                slips: slips,
                total: total,
                grade: grade,
                coins: coins,
                settledAt: settledAt,
                rowid: rowid,
              ),
          withReferenceMapper: (p0) => p0
              .map(
                (e) => (
                  e.readTable<$NightResultsTable, NightResultRow>(table),
                  $$NightResultsTableReferences(db, table, e),
                ),
              )
              .toList(),
          prefetchHooksCallback: ({nightId = false}) {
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
                    if (nightId) {
                      state = state.withJoin(
                        currentTable: table,
                        currentColumn: table.nightId,
                        referencedTable: $$NightResultsTableReferences
                            ._nightIdTable(db),
                        referencedColumn: $$NightResultsTableReferences
                            ._nightIdTable(db)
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

typedef $$NightResultsTableProcessedTableManager =
    ProcessedTableManager<
      _$AppDatabase,
      $NightResultsTable,
      NightResultRow,
      $$NightResultsTableFilterComposer,
      $$NightResultsTableOrderingComposer,
      $$NightResultsTableAnnotationComposer,
      $$NightResultsTableCreateCompanionBuilder,
      $$NightResultsTableUpdateCompanionBuilder,
      (NightResultRow, $$NightResultsTableReferences),
      NightResultRow,
      PrefetchHooks Function({bool nightId})
    >;
typedef $$ArrivalsTableCreateCompanionBuilder = ArrivalsCompanion Function({
  required String nightId,
  required int position,
  required String guestId,
  Value<int> rowid,
});
typedef $$ArrivalsTableUpdateCompanionBuilder = ArrivalsCompanion Function({
  Value<String> nightId,
  Value<int> position,
  Value<String> guestId,
  Value<int> rowid,
});

class $$ArrivalsTableFilterComposer
    extends Composer<_$AppDatabase, $ArrivalsTable> {
  $$ArrivalsTableFilterComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  ColumnFilters<int> get position => $composableBuilder(
    column: $table.position,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get guestId => $composableBuilder(
    column: $table.guestId,
    builder: (column) => ColumnFilters(column),
  );
}

class $$ArrivalsTableOrderingComposer
    extends Composer<_$AppDatabase, $ArrivalsTable> {
  $$ArrivalsTableOrderingComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  ColumnOrderings<int> get position => $composableBuilder(
    column: $table.position,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get guestId => $composableBuilder(
    column: $table.guestId,
    builder: (column) => ColumnOrderings(column),
  );
}

class $$ArrivalsTableAnnotationComposer
    extends Composer<_$AppDatabase, $ArrivalsTable> {
  $$ArrivalsTableAnnotationComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  GeneratedColumn<int> get position =>
      $composableBuilder(column: $table.position, builder: (column) => column);

  GeneratedColumn<String> get guestId =>
      $composableBuilder(column: $table.guestId, builder: (column) => column);
}

class $$ArrivalsTableTableManager
    extends
        RootTableManager<
          _$AppDatabase,
          $ArrivalsTable,
          ArrivalRow,
          $$ArrivalsTableFilterComposer,
          $$ArrivalsTableOrderingComposer,
          $$ArrivalsTableAnnotationComposer,
          $$ArrivalsTableCreateCompanionBuilder,
          $$ArrivalsTableUpdateCompanionBuilder,
          (
            ArrivalRow,
            BaseReferences<_$AppDatabase, $ArrivalsTable, ArrivalRow>,
          ),
          ArrivalRow,
          PrefetchHooks Function()
        > {
  $$ArrivalsTableTableManager(_$AppDatabase db, $ArrivalsTable table)
    : super(
        TableManagerState(
          db: db,
          table: table,
          createFilteringComposer: () =>
              $$ArrivalsTableFilterComposer($db: db, $table: table),
          createOrderingComposer: () =>
              $$ArrivalsTableOrderingComposer($db: db, $table: table),
          createComputedFieldComposer: () =>
              $$ArrivalsTableAnnotationComposer($db: db, $table: table),
          updateCompanionCallback:
              ({
                Value<String> nightId = const Value.absent(),
                Value<int> position = const Value.absent(),
                Value<String> guestId = const Value.absent(),
                Value<int> rowid = const Value.absent(),
              }) => ArrivalsCompanion(
                nightId: nightId,
                position: position,
                guestId: guestId,
                rowid: rowid,
              ),
          createCompanionCallback:
              ({
                required String nightId,
                required int position,
                required String guestId,
                Value<int> rowid = const Value.absent(),
              }) => ArrivalsCompanion.insert(
                nightId: nightId,
                position: position,
                guestId: guestId,
                rowid: rowid,
              ),
          withReferenceMapper: (p0) => p0
              .map(
                (e) => (
                  e.readTable<$ArrivalsTable, ArrivalRow>(table),
                  BaseReferences<_$AppDatabase, $ArrivalsTable, ArrivalRow>(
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

typedef $$ArrivalsTableProcessedTableManager =
    ProcessedTableManager<
      _$AppDatabase,
      $ArrivalsTable,
      ArrivalRow,
      $$ArrivalsTableFilterComposer,
      $$ArrivalsTableOrderingComposer,
      $$ArrivalsTableAnnotationComposer,
      $$ArrivalsTableCreateCompanionBuilder,
      $$ArrivalsTableUpdateCompanionBuilder,
      (ArrivalRow, BaseReferences<_$AppDatabase, $ArrivalsTable, ArrivalRow>),
      ArrivalRow,
      PrefetchHooks Function()
    >;
typedef $$InnsTableCreateCompanionBuilder = InnsCompanion Function({
  required String id,
  required String name,
  required int seed,
  Value<int> rowid,
});
typedef $$InnsTableUpdateCompanionBuilder = InnsCompanion Function({
  Value<String> id,
  Value<String> name,
  Value<int> seed,
  Value<int> rowid,
});

final class $$InnsTableReferences
    extends BaseReferences<_$AppDatabase, $InnsTable, InnRow> {
  $$InnsTableReferences(super.$_db, super.$_table, super.$_typedResult);

  static MultiTypedResultKey<$AreasTable, List<AreaRow>> _areasRefsTable(
    _$AppDatabase db,
  ) => MultiTypedResultKey.fromTable(
    db.areas,
    aliasName: 'inns__id__areas__inn_id',
  );

  $$AreasTableProcessedTableManager get areasRefs {
    final manager = $$AreasTableTableManager(
      $_db,
      $_db.areas,
    ).filter((f) => f.innId.id.sqlEquals($_itemColumn<String>('id')!));

    final cache = $_typedResult.readTableOrNull(_areasRefsTable($_db));
    return ProcessedTableManager(
      manager.$state.copyWith(prefetchedData: cache),
    );
  }
}

class $$InnsTableFilterComposer extends Composer<_$AppDatabase, $InnsTable> {
  $$InnsTableFilterComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  ColumnFilters<String> get id => $composableBuilder(
    column: $table.id,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get name => $composableBuilder(
    column: $table.name,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<int> get seed => $composableBuilder(
    column: $table.seed,
    builder: (column) => ColumnFilters(column),
  );

  Expression<bool> areasRefs(
    Expression<bool> Function($$AreasTableFilterComposer f) f,
  ) {
    final $$AreasTableFilterComposer composer = $composerBuilder(
      composer: this,
      getCurrentColumn: (t) => t.id,
      referencedTable: $db.areas,
      getReferencedColumn: (t) => t.innId,
      builder:
          (
            joinBuilder, {
            $addJoinBuilderToRootComposer,
            $removeJoinBuilderFromRootComposer,
          }) => $$AreasTableFilterComposer(
            $db: $db,
            $table: $db.areas,
            $addJoinBuilderToRootComposer: $addJoinBuilderToRootComposer,
            joinBuilder: joinBuilder,
            $removeJoinBuilderFromRootComposer:
                $removeJoinBuilderFromRootComposer,
          ),
    );
    return f(composer);
  }
}

class $$InnsTableOrderingComposer extends Composer<_$AppDatabase, $InnsTable> {
  $$InnsTableOrderingComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  ColumnOrderings<String> get id => $composableBuilder(
    column: $table.id,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get name => $composableBuilder(
    column: $table.name,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<int> get seed => $composableBuilder(
    column: $table.seed,
    builder: (column) => ColumnOrderings(column),
  );
}

class $$InnsTableAnnotationComposer
    extends Composer<_$AppDatabase, $InnsTable> {
  $$InnsTableAnnotationComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  GeneratedColumn<String> get id =>
      $composableBuilder(column: $table.id, builder: (column) => column);

  GeneratedColumn<String> get name =>
      $composableBuilder(column: $table.name, builder: (column) => column);

  GeneratedColumn<int> get seed =>
      $composableBuilder(column: $table.seed, builder: (column) => column);

  Expression<T> areasRefs<T extends Object>(
    Expression<T> Function($$AreasTableAnnotationComposer a) f,
  ) {
    final $$AreasTableAnnotationComposer composer = $composerBuilder(
      composer: this,
      getCurrentColumn: (t) => t.id,
      referencedTable: $db.areas,
      getReferencedColumn: (t) => t.innId,
      builder:
          (
            joinBuilder, {
            $addJoinBuilderToRootComposer,
            $removeJoinBuilderFromRootComposer,
          }) => $$AreasTableAnnotationComposer(
            $db: $db,
            $table: $db.areas,
            $addJoinBuilderToRootComposer: $addJoinBuilderToRootComposer,
            joinBuilder: joinBuilder,
            $removeJoinBuilderFromRootComposer:
                $removeJoinBuilderFromRootComposer,
          ),
    );
    return f(composer);
  }
}

class $$InnsTableTableManager
    extends
        RootTableManager<
          _$AppDatabase,
          $InnsTable,
          InnRow,
          $$InnsTableFilterComposer,
          $$InnsTableOrderingComposer,
          $$InnsTableAnnotationComposer,
          $$InnsTableCreateCompanionBuilder,
          $$InnsTableUpdateCompanionBuilder,
          (InnRow, $$InnsTableReferences),
          InnRow,
          PrefetchHooks Function({bool areasRefs})
        > {
  $$InnsTableTableManager(_$AppDatabase db, $InnsTable table)
    : super(
        TableManagerState(
          db: db,
          table: table,
          createFilteringComposer: () =>
              $$InnsTableFilterComposer($db: db, $table: table),
          createOrderingComposer: () =>
              $$InnsTableOrderingComposer($db: db, $table: table),
          createComputedFieldComposer: () =>
              $$InnsTableAnnotationComposer($db: db, $table: table),
          updateCompanionCallback: ({
            Value<String> id = const Value.absent(),
            Value<String> name = const Value.absent(),
            Value<int> seed = const Value.absent(),
            Value<int> rowid = const Value.absent(),
          }) => InnsCompanion(id: id, name: name, seed: seed, rowid: rowid),
          createCompanionCallback:
              ({
                required String id,
                required String name,
                required int seed,
                Value<int> rowid = const Value.absent(),
              }) => InnsCompanion.insert(
                id: id,
                name: name,
                seed: seed,
                rowid: rowid,
              ),
          withReferenceMapper: (p0) => p0
              .map(
                (e) => (
                  e.readTable<$InnsTable, InnRow>(table),
                  $$InnsTableReferences(db, table, e),
                ),
              )
              .toList(),
          prefetchHooksCallback: ({areasRefs = false}) {
            return PrefetchHooks(
              db: db,
              explicitlyWatchedTables: [if (areasRefs) db.areas],
              addJoins: null,
              getPrefetchedDataCallback: (items) async {
                return [
                  if (areasRefs)
                    await $_getPrefetchedDataByColumns<
                      InnRow,
                      $InnsTable,
                      AreaRow,
                      $AreasTable
                    >(
                      currentTable: table,
                      referencedTable: $$InnsTableReferences._areasRefsTable(
                        db,
                      ),
                      managerFromTypedResult: (p0) =>
                          $$InnsTableReferences(db, table, p0).areasRefs,
                      currentColumn: 'id',
                      referencedColumn: 'inn_id',
                      typedResults: items,
                    ),
                ];
              },
            );
          },
        ),
      );
}

typedef $$InnsTableProcessedTableManager =
    ProcessedTableManager<
      _$AppDatabase,
      $InnsTable,
      InnRow,
      $$InnsTableFilterComposer,
      $$InnsTableOrderingComposer,
      $$InnsTableAnnotationComposer,
      $$InnsTableCreateCompanionBuilder,
      $$InnsTableUpdateCompanionBuilder,
      (InnRow, $$InnsTableReferences),
      InnRow,
      PrefetchHooks Function({bool areasRefs})
    >;
typedef $$AreasTableCreateCompanionBuilder = AreasCompanion Function({
  required String innId,
  required AreaId area,
  required int level,
  required int damage,
  Value<int> rowid,
});
typedef $$AreasTableUpdateCompanionBuilder = AreasCompanion Function({
  Value<String> innId,
  Value<AreaId> area,
  Value<int> level,
  Value<int> damage,
  Value<int> rowid,
});

final class $$AreasTableReferences
    extends BaseReferences<_$AppDatabase, $AreasTable, AreaRow> {
  $$AreasTableReferences(super.$_db, super.$_table, super.$_typedResult);

  static $InnsTable _innIdTable(_$AppDatabase db) =>
      db.inns.createAlias('areas__inn_id__inns__id');

  $$InnsTableProcessedTableManager get innId {
    final $_column = $_itemColumn<String>('inn_id')!;

    final manager = $$InnsTableTableManager(
      $_db,
      $_db.inns,
    ).filter((f) => f.id.sqlEquals($_column));
    final item = $_typedResult.readTableOrNull(_innIdTable($_db));
    if (item == null) return manager;
    return ProcessedTableManager(
      manager.$state.copyWith(prefetchedData: [item]),
    );
  }
}

class $$AreasTableFilterComposer extends Composer<_$AppDatabase, $AreasTable> {
  $$AreasTableFilterComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  ColumnWithTypeConverterFilters<AreaId, AreaId, String> get area =>
      $composableBuilder(
        column: $table.area,
        builder: (column) => ColumnWithTypeConverterFilters(column),
      );

  ColumnFilters<int> get level => $composableBuilder(
    column: $table.level,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<int> get damage => $composableBuilder(
    column: $table.damage,
    builder: (column) => ColumnFilters(column),
  );

  $$InnsTableFilterComposer get innId {
    final $$InnsTableFilterComposer composer = $composerBuilder(
      composer: this,
      getCurrentColumn: (t) => t.innId,
      referencedTable: $db.inns,
      getReferencedColumn: (t) => t.id,
      builder:
          (
            joinBuilder, {
            $addJoinBuilderToRootComposer,
            $removeJoinBuilderFromRootComposer,
          }) => $$InnsTableFilterComposer(
            $db: $db,
            $table: $db.inns,
            $addJoinBuilderToRootComposer: $addJoinBuilderToRootComposer,
            joinBuilder: joinBuilder,
            $removeJoinBuilderFromRootComposer:
                $removeJoinBuilderFromRootComposer,
          ),
    );
    return composer;
  }
}

class $$AreasTableOrderingComposer
    extends Composer<_$AppDatabase, $AreasTable> {
  $$AreasTableOrderingComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  ColumnOrderings<String> get area => $composableBuilder(
    column: $table.area,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<int> get level => $composableBuilder(
    column: $table.level,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<int> get damage => $composableBuilder(
    column: $table.damage,
    builder: (column) => ColumnOrderings(column),
  );

  $$InnsTableOrderingComposer get innId {
    final $$InnsTableOrderingComposer composer = $composerBuilder(
      composer: this,
      getCurrentColumn: (t) => t.innId,
      referencedTable: $db.inns,
      getReferencedColumn: (t) => t.id,
      builder:
          (
            joinBuilder, {
            $addJoinBuilderToRootComposer,
            $removeJoinBuilderFromRootComposer,
          }) => $$InnsTableOrderingComposer(
            $db: $db,
            $table: $db.inns,
            $addJoinBuilderToRootComposer: $addJoinBuilderToRootComposer,
            joinBuilder: joinBuilder,
            $removeJoinBuilderFromRootComposer:
                $removeJoinBuilderFromRootComposer,
          ),
    );
    return composer;
  }
}

class $$AreasTableAnnotationComposer
    extends Composer<_$AppDatabase, $AreasTable> {
  $$AreasTableAnnotationComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  GeneratedColumnWithTypeConverter<AreaId, String> get area =>
      $composableBuilder(column: $table.area, builder: (column) => column);

  GeneratedColumn<int> get level =>
      $composableBuilder(column: $table.level, builder: (column) => column);

  GeneratedColumn<int> get damage =>
      $composableBuilder(column: $table.damage, builder: (column) => column);

  $$InnsTableAnnotationComposer get innId {
    final $$InnsTableAnnotationComposer composer = $composerBuilder(
      composer: this,
      getCurrentColumn: (t) => t.innId,
      referencedTable: $db.inns,
      getReferencedColumn: (t) => t.id,
      builder:
          (
            joinBuilder, {
            $addJoinBuilderToRootComposer,
            $removeJoinBuilderFromRootComposer,
          }) => $$InnsTableAnnotationComposer(
            $db: $db,
            $table: $db.inns,
            $addJoinBuilderToRootComposer: $addJoinBuilderToRootComposer,
            joinBuilder: joinBuilder,
            $removeJoinBuilderFromRootComposer:
                $removeJoinBuilderFromRootComposer,
          ),
    );
    return composer;
  }
}

class $$AreasTableTableManager
    extends
        RootTableManager<
          _$AppDatabase,
          $AreasTable,
          AreaRow,
          $$AreasTableFilterComposer,
          $$AreasTableOrderingComposer,
          $$AreasTableAnnotationComposer,
          $$AreasTableCreateCompanionBuilder,
          $$AreasTableUpdateCompanionBuilder,
          (AreaRow, $$AreasTableReferences),
          AreaRow,
          PrefetchHooks Function({bool innId})
        > {
  $$AreasTableTableManager(_$AppDatabase db, $AreasTable table)
    : super(
        TableManagerState(
          db: db,
          table: table,
          createFilteringComposer: () =>
              $$AreasTableFilterComposer($db: db, $table: table),
          createOrderingComposer: () =>
              $$AreasTableOrderingComposer($db: db, $table: table),
          createComputedFieldComposer: () =>
              $$AreasTableAnnotationComposer($db: db, $table: table),
          updateCompanionCallback:
              ({
                Value<String> innId = const Value.absent(),
                Value<AreaId> area = const Value.absent(),
                Value<int> level = const Value.absent(),
                Value<int> damage = const Value.absent(),
                Value<int> rowid = const Value.absent(),
              }) => AreasCompanion(
                innId: innId,
                area: area,
                level: level,
                damage: damage,
                rowid: rowid,
              ),
          createCompanionCallback:
              ({
                required String innId,
                required AreaId area,
                required int level,
                required int damage,
                Value<int> rowid = const Value.absent(),
              }) => AreasCompanion.insert(
                innId: innId,
                area: area,
                level: level,
                damage: damage,
                rowid: rowid,
              ),
          withReferenceMapper: (p0) => p0
              .map(
                (e) => (
                  e.readTable<$AreasTable, AreaRow>(table),
                  $$AreasTableReferences(db, table, e),
                ),
              )
              .toList(),
          prefetchHooksCallback: ({innId = false}) {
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
                    if (innId) {
                      state = state.withJoin(
                        currentTable: table,
                        currentColumn: table.innId,
                        referencedTable: $$AreasTableReferences._innIdTable(db),
                        referencedColumn: $$AreasTableReferences
                            ._innIdTable(db)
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

typedef $$AreasTableProcessedTableManager =
    ProcessedTableManager<
      _$AppDatabase,
      $AreasTable,
      AreaRow,
      $$AreasTableFilterComposer,
      $$AreasTableOrderingComposer,
      $$AreasTableAnnotationComposer,
      $$AreasTableCreateCompanionBuilder,
      $$AreasTableUpdateCompanionBuilder,
      (AreaRow, $$AreasTableReferences),
      AreaRow,
      PrefetchHooks Function({bool innId})
    >;
typedef $$OwnedDecorationsTableCreateCompanionBuilder =
    OwnedDecorationsCompanion Function({
      required String id,
      required String decorationId,
      Value<AreaId?> area,
      Value<int?> x,
      Value<int?> y,
      Value<int> rowid,
    });
typedef $$OwnedDecorationsTableUpdateCompanionBuilder =
    OwnedDecorationsCompanion Function({
      Value<String> id,
      Value<String> decorationId,
      Value<AreaId?> area,
      Value<int?> x,
      Value<int?> y,
      Value<int> rowid,
    });

class $$OwnedDecorationsTableFilterComposer
    extends Composer<_$AppDatabase, $OwnedDecorationsTable> {
  $$OwnedDecorationsTableFilterComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  ColumnFilters<String> get id => $composableBuilder(
    column: $table.id,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get decorationId => $composableBuilder(
    column: $table.decorationId,
    builder: (column) => ColumnFilters(column),
  );

  ColumnWithTypeConverterFilters<AreaId?, AreaId, String> get area =>
      $composableBuilder(
        column: $table.area,
        builder: (column) => ColumnWithTypeConverterFilters(column),
      );

  ColumnFilters<int> get x => $composableBuilder(
    column: $table.x,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<int> get y => $composableBuilder(
    column: $table.y,
    builder: (column) => ColumnFilters(column),
  );
}

class $$OwnedDecorationsTableOrderingComposer
    extends Composer<_$AppDatabase, $OwnedDecorationsTable> {
  $$OwnedDecorationsTableOrderingComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  ColumnOrderings<String> get id => $composableBuilder(
    column: $table.id,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get decorationId => $composableBuilder(
    column: $table.decorationId,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get area => $composableBuilder(
    column: $table.area,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<int> get x => $composableBuilder(
    column: $table.x,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<int> get y => $composableBuilder(
    column: $table.y,
    builder: (column) => ColumnOrderings(column),
  );
}

class $$OwnedDecorationsTableAnnotationComposer
    extends Composer<_$AppDatabase, $OwnedDecorationsTable> {
  $$OwnedDecorationsTableAnnotationComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  GeneratedColumn<String> get id =>
      $composableBuilder(column: $table.id, builder: (column) => column);

  GeneratedColumn<String> get decorationId => $composableBuilder(
    column: $table.decorationId,
    builder: (column) => column,
  );

  GeneratedColumnWithTypeConverter<AreaId?, String> get area =>
      $composableBuilder(column: $table.area, builder: (column) => column);

  GeneratedColumn<int> get x =>
      $composableBuilder(column: $table.x, builder: (column) => column);

  GeneratedColumn<int> get y =>
      $composableBuilder(column: $table.y, builder: (column) => column);
}

class $$OwnedDecorationsTableTableManager
    extends
        RootTableManager<
          _$AppDatabase,
          $OwnedDecorationsTable,
          OwnedDecorationRow,
          $$OwnedDecorationsTableFilterComposer,
          $$OwnedDecorationsTableOrderingComposer,
          $$OwnedDecorationsTableAnnotationComposer,
          $$OwnedDecorationsTableCreateCompanionBuilder,
          $$OwnedDecorationsTableUpdateCompanionBuilder,
          (
            OwnedDecorationRow,
            BaseReferences<
              _$AppDatabase,
              $OwnedDecorationsTable,
              OwnedDecorationRow
            >,
          ),
          OwnedDecorationRow,
          PrefetchHooks Function()
        > {
  $$OwnedDecorationsTableTableManager(
    _$AppDatabase db,
    $OwnedDecorationsTable table,
  ) : super(
        TableManagerState(
          db: db,
          table: table,
          createFilteringComposer: () =>
              $$OwnedDecorationsTableFilterComposer($db: db, $table: table),
          createOrderingComposer: () =>
              $$OwnedDecorationsTableOrderingComposer($db: db, $table: table),
          createComputedFieldComposer: () =>
              $$OwnedDecorationsTableAnnotationComposer($db: db, $table: table),
          updateCompanionCallback:
              ({
                Value<String> id = const Value.absent(),
                Value<String> decorationId = const Value.absent(),
                Value<AreaId?> area = const Value.absent(),
                Value<int?> x = const Value.absent(),
                Value<int?> y = const Value.absent(),
                Value<int> rowid = const Value.absent(),
              }) => OwnedDecorationsCompanion(
                id: id,
                decorationId: decorationId,
                area: area,
                x: x,
                y: y,
                rowid: rowid,
              ),
          createCompanionCallback:
              ({
                required String id,
                required String decorationId,
                Value<AreaId?> area = const Value.absent(),
                Value<int?> x = const Value.absent(),
                Value<int?> y = const Value.absent(),
                Value<int> rowid = const Value.absent(),
              }) => OwnedDecorationsCompanion.insert(
                id: id,
                decorationId: decorationId,
                area: area,
                x: x,
                y: y,
                rowid: rowid,
              ),
          withReferenceMapper: (p0) => p0
              .map(
                (e) => (
                  e.readTable<$OwnedDecorationsTable, OwnedDecorationRow>(
                    table,
                  ),
                  BaseReferences<
                    _$AppDatabase,
                    $OwnedDecorationsTable,
                    OwnedDecorationRow
                  >(db, table, e),
                ),
              )
              .toList(),
          prefetchHooksCallback: null,
        ),
      );
}

typedef $$OwnedDecorationsTableProcessedTableManager =
    ProcessedTableManager<
      _$AppDatabase,
      $OwnedDecorationsTable,
      OwnedDecorationRow,
      $$OwnedDecorationsTableFilterComposer,
      $$OwnedDecorationsTableOrderingComposer,
      $$OwnedDecorationsTableAnnotationComposer,
      $$OwnedDecorationsTableCreateCompanionBuilder,
      $$OwnedDecorationsTableUpdateCompanionBuilder,
      (
        OwnedDecorationRow,
        BaseReferences<
          _$AppDatabase,
          $OwnedDecorationsTable,
          OwnedDecorationRow
        >,
      ),
      OwnedDecorationRow,
      PrefetchHooks Function()
    >;
typedef $$CoinEntriesTableCreateCompanionBuilder =
    CoinEntriesCompanion Function({
      required String id,
      required int amount,
      required CoinReason reason,
      required DateTime at,
      Value<int> rowid,
    });
typedef $$CoinEntriesTableUpdateCompanionBuilder =
    CoinEntriesCompanion Function({
      Value<String> id,
      Value<int> amount,
      Value<CoinReason> reason,
      Value<DateTime> at,
      Value<int> rowid,
    });

class $$CoinEntriesTableFilterComposer
    extends Composer<_$AppDatabase, $CoinEntriesTable> {
  $$CoinEntriesTableFilterComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  ColumnFilters<String> get id => $composableBuilder(
    column: $table.id,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<int> get amount => $composableBuilder(
    column: $table.amount,
    builder: (column) => ColumnFilters(column),
  );

  ColumnWithTypeConverterFilters<CoinReason, CoinReason, String> get reason =>
      $composableBuilder(
        column: $table.reason,
        builder: (column) => ColumnWithTypeConverterFilters(column),
      );

  ColumnWithTypeConverterFilters<DateTime, DateTime, int> get at =>
      $composableBuilder(
        column: $table.at,
        builder: (column) => ColumnWithTypeConverterFilters(column),
      );
}

class $$CoinEntriesTableOrderingComposer
    extends Composer<_$AppDatabase, $CoinEntriesTable> {
  $$CoinEntriesTableOrderingComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  ColumnOrderings<String> get id => $composableBuilder(
    column: $table.id,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<int> get amount => $composableBuilder(
    column: $table.amount,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get reason => $composableBuilder(
    column: $table.reason,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<int> get at => $composableBuilder(
    column: $table.at,
    builder: (column) => ColumnOrderings(column),
  );
}

class $$CoinEntriesTableAnnotationComposer
    extends Composer<_$AppDatabase, $CoinEntriesTable> {
  $$CoinEntriesTableAnnotationComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  GeneratedColumn<String> get id =>
      $composableBuilder(column: $table.id, builder: (column) => column);

  GeneratedColumn<int> get amount =>
      $composableBuilder(column: $table.amount, builder: (column) => column);

  GeneratedColumnWithTypeConverter<CoinReason, String> get reason =>
      $composableBuilder(column: $table.reason, builder: (column) => column);

  GeneratedColumnWithTypeConverter<DateTime, int> get at =>
      $composableBuilder(column: $table.at, builder: (column) => column);
}

class $$CoinEntriesTableTableManager
    extends
        RootTableManager<
          _$AppDatabase,
          $CoinEntriesTable,
          CoinEntryRow,
          $$CoinEntriesTableFilterComposer,
          $$CoinEntriesTableOrderingComposer,
          $$CoinEntriesTableAnnotationComposer,
          $$CoinEntriesTableCreateCompanionBuilder,
          $$CoinEntriesTableUpdateCompanionBuilder,
          (
            CoinEntryRow,
            BaseReferences<_$AppDatabase, $CoinEntriesTable, CoinEntryRow>,
          ),
          CoinEntryRow,
          PrefetchHooks Function()
        > {
  $$CoinEntriesTableTableManager(_$AppDatabase db, $CoinEntriesTable table)
    : super(
        TableManagerState(
          db: db,
          table: table,
          createFilteringComposer: () =>
              $$CoinEntriesTableFilterComposer($db: db, $table: table),
          createOrderingComposer: () =>
              $$CoinEntriesTableOrderingComposer($db: db, $table: table),
          createComputedFieldComposer: () =>
              $$CoinEntriesTableAnnotationComposer($db: db, $table: table),
          updateCompanionCallback:
              ({
                Value<String> id = const Value.absent(),
                Value<int> amount = const Value.absent(),
                Value<CoinReason> reason = const Value.absent(),
                Value<DateTime> at = const Value.absent(),
                Value<int> rowid = const Value.absent(),
              }) => CoinEntriesCompanion(
                id: id,
                amount: amount,
                reason: reason,
                at: at,
                rowid: rowid,
              ),
          createCompanionCallback:
              ({
                required String id,
                required int amount,
                required CoinReason reason,
                required DateTime at,
                Value<int> rowid = const Value.absent(),
              }) => CoinEntriesCompanion.insert(
                id: id,
                amount: amount,
                reason: reason,
                at: at,
                rowid: rowid,
              ),
          withReferenceMapper: (p0) => p0
              .map(
                (e) => (
                  e.readTable<$CoinEntriesTable, CoinEntryRow>(table),
                  BaseReferences<
                    _$AppDatabase,
                    $CoinEntriesTable,
                    CoinEntryRow
                  >(db, table, e),
                ),
              )
              .toList(),
          prefetchHooksCallback: null,
        ),
      );
}

typedef $$CoinEntriesTableProcessedTableManager =
    ProcessedTableManager<
      _$AppDatabase,
      $CoinEntriesTable,
      CoinEntryRow,
      $$CoinEntriesTableFilterComposer,
      $$CoinEntriesTableOrderingComposer,
      $$CoinEntriesTableAnnotationComposer,
      $$CoinEntriesTableCreateCompanionBuilder,
      $$CoinEntriesTableUpdateCompanionBuilder,
      (
        CoinEntryRow,
        BaseReferences<_$AppDatabase, $CoinEntriesTable, CoinEntryRow>,
      ),
      CoinEntryRow,
      PrefetchHooks Function()
    >;
typedef $$StreaksTableCreateCompanionBuilder = StreaksCompanion Function({
  Value<int> id,
  required int current,
  required int best,
  required int candles,
  Value<LocalDate?> lastDate,
  Value<DateTime?> lastBedtime,
  Value<DateTime?> lastWakeTime,
  Value<Duration?> lastBedtimeOffset,
  Value<Duration?> lastWakeOffset,
});
typedef $$StreaksTableUpdateCompanionBuilder = StreaksCompanion Function({
  Value<int> id,
  Value<int> current,
  Value<int> best,
  Value<int> candles,
  Value<LocalDate?> lastDate,
  Value<DateTime?> lastBedtime,
  Value<DateTime?> lastWakeTime,
  Value<Duration?> lastBedtimeOffset,
  Value<Duration?> lastWakeOffset,
});

class $$StreaksTableFilterComposer
    extends Composer<_$AppDatabase, $StreaksTable> {
  $$StreaksTableFilterComposer({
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

  ColumnFilters<int> get current => $composableBuilder(
    column: $table.current,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<int> get best => $composableBuilder(
    column: $table.best,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<int> get candles => $composableBuilder(
    column: $table.candles,
    builder: (column) => ColumnFilters(column),
  );

  ColumnWithTypeConverterFilters<LocalDate?, LocalDate, String> get lastDate =>
      $composableBuilder(
        column: $table.lastDate,
        builder: (column) => ColumnWithTypeConverterFilters(column),
      );

  ColumnWithTypeConverterFilters<DateTime?, DateTime, int> get lastBedtime =>
      $composableBuilder(
        column: $table.lastBedtime,
        builder: (column) => ColumnWithTypeConverterFilters(column),
      );

  ColumnWithTypeConverterFilters<DateTime?, DateTime, int> get lastWakeTime =>
      $composableBuilder(
        column: $table.lastWakeTime,
        builder: (column) => ColumnWithTypeConverterFilters(column),
      );

  ColumnWithTypeConverterFilters<Duration?, Duration, int>
  get lastBedtimeOffset => $composableBuilder(
    column: $table.lastBedtimeOffset,
    builder: (column) => ColumnWithTypeConverterFilters(column),
  );

  ColumnWithTypeConverterFilters<Duration?, Duration, int> get lastWakeOffset =>
      $composableBuilder(
        column: $table.lastWakeOffset,
        builder: (column) => ColumnWithTypeConverterFilters(column),
      );
}

class $$StreaksTableOrderingComposer
    extends Composer<_$AppDatabase, $StreaksTable> {
  $$StreaksTableOrderingComposer({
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

  ColumnOrderings<int> get current => $composableBuilder(
    column: $table.current,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<int> get best => $composableBuilder(
    column: $table.best,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<int> get candles => $composableBuilder(
    column: $table.candles,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get lastDate => $composableBuilder(
    column: $table.lastDate,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<int> get lastBedtime => $composableBuilder(
    column: $table.lastBedtime,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<int> get lastWakeTime => $composableBuilder(
    column: $table.lastWakeTime,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<int> get lastBedtimeOffset => $composableBuilder(
    column: $table.lastBedtimeOffset,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<int> get lastWakeOffset => $composableBuilder(
    column: $table.lastWakeOffset,
    builder: (column) => ColumnOrderings(column),
  );
}

class $$StreaksTableAnnotationComposer
    extends Composer<_$AppDatabase, $StreaksTable> {
  $$StreaksTableAnnotationComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  GeneratedColumn<int> get id =>
      $composableBuilder(column: $table.id, builder: (column) => column);

  GeneratedColumn<int> get current =>
      $composableBuilder(column: $table.current, builder: (column) => column);

  GeneratedColumn<int> get best =>
      $composableBuilder(column: $table.best, builder: (column) => column);

  GeneratedColumn<int> get candles =>
      $composableBuilder(column: $table.candles, builder: (column) => column);

  GeneratedColumnWithTypeConverter<LocalDate?, String> get lastDate =>
      $composableBuilder(column: $table.lastDate, builder: (column) => column);

  GeneratedColumnWithTypeConverter<DateTime?, int> get lastBedtime =>
      $composableBuilder(
        column: $table.lastBedtime,
        builder: (column) => column,
      );

  GeneratedColumnWithTypeConverter<DateTime?, int> get lastWakeTime =>
      $composableBuilder(
        column: $table.lastWakeTime,
        builder: (column) => column,
      );

  GeneratedColumnWithTypeConverter<Duration?, int> get lastBedtimeOffset =>
      $composableBuilder(
        column: $table.lastBedtimeOffset,
        builder: (column) => column,
      );

  GeneratedColumnWithTypeConverter<Duration?, int> get lastWakeOffset =>
      $composableBuilder(
        column: $table.lastWakeOffset,
        builder: (column) => column,
      );
}

class $$StreaksTableTableManager
    extends
        RootTableManager<
          _$AppDatabase,
          $StreaksTable,
          StreakRow,
          $$StreaksTableFilterComposer,
          $$StreaksTableOrderingComposer,
          $$StreaksTableAnnotationComposer,
          $$StreaksTableCreateCompanionBuilder,
          $$StreaksTableUpdateCompanionBuilder,
          (StreakRow, BaseReferences<_$AppDatabase, $StreaksTable, StreakRow>),
          StreakRow,
          PrefetchHooks Function()
        > {
  $$StreaksTableTableManager(_$AppDatabase db, $StreaksTable table)
    : super(
        TableManagerState(
          db: db,
          table: table,
          createFilteringComposer: () =>
              $$StreaksTableFilterComposer($db: db, $table: table),
          createOrderingComposer: () =>
              $$StreaksTableOrderingComposer($db: db, $table: table),
          createComputedFieldComposer: () =>
              $$StreaksTableAnnotationComposer($db: db, $table: table),
          updateCompanionCallback:
              ({
                Value<int> id = const Value.absent(),
                Value<int> current = const Value.absent(),
                Value<int> best = const Value.absent(),
                Value<int> candles = const Value.absent(),
                Value<LocalDate?> lastDate = const Value.absent(),
                Value<DateTime?> lastBedtime = const Value.absent(),
                Value<DateTime?> lastWakeTime = const Value.absent(),
                Value<Duration?> lastBedtimeOffset = const Value.absent(),
                Value<Duration?> lastWakeOffset = const Value.absent(),
              }) => StreaksCompanion(
                id: id,
                current: current,
                best: best,
                candles: candles,
                lastDate: lastDate,
                lastBedtime: lastBedtime,
                lastWakeTime: lastWakeTime,
                lastBedtimeOffset: lastBedtimeOffset,
                lastWakeOffset: lastWakeOffset,
              ),
          createCompanionCallback:
              ({
                Value<int> id = const Value.absent(),
                required int current,
                required int best,
                required int candles,
                Value<LocalDate?> lastDate = const Value.absent(),
                Value<DateTime?> lastBedtime = const Value.absent(),
                Value<DateTime?> lastWakeTime = const Value.absent(),
                Value<Duration?> lastBedtimeOffset = const Value.absent(),
                Value<Duration?> lastWakeOffset = const Value.absent(),
              }) => StreaksCompanion.insert(
                id: id,
                current: current,
                best: best,
                candles: candles,
                lastDate: lastDate,
                lastBedtime: lastBedtime,
                lastWakeTime: lastWakeTime,
                lastBedtimeOffset: lastBedtimeOffset,
                lastWakeOffset: lastWakeOffset,
              ),
          withReferenceMapper: (p0) => p0
              .map(
                (e) => (
                  e.readTable<$StreaksTable, StreakRow>(table),
                  BaseReferences<_$AppDatabase, $StreaksTable, StreakRow>(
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

typedef $$StreaksTableProcessedTableManager =
    ProcessedTableManager<
      _$AppDatabase,
      $StreaksTable,
      StreakRow,
      $$StreaksTableFilterComposer,
      $$StreaksTableOrderingComposer,
      $$StreaksTableAnnotationComposer,
      $$StreaksTableCreateCompanionBuilder,
      $$StreaksTableUpdateCompanionBuilder,
      (StreakRow, BaseReferences<_$AppDatabase, $StreaksTable, StreakRow>),
      StreakRow,
      PrefetchHooks Function()
    >;
typedef $$GuestEntriesTableCreateCompanionBuilder =
    GuestEntriesCompanion Function({
      required String guestId,
      required LocalDate firstVisit,
      required LocalDate lastVisit,
      required int visits,
      Value<int> rowid,
    });
typedef $$GuestEntriesTableUpdateCompanionBuilder =
    GuestEntriesCompanion Function({
      Value<String> guestId,
      Value<LocalDate> firstVisit,
      Value<LocalDate> lastVisit,
      Value<int> visits,
      Value<int> rowid,
    });

class $$GuestEntriesTableFilterComposer
    extends Composer<_$AppDatabase, $GuestEntriesTable> {
  $$GuestEntriesTableFilterComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  ColumnFilters<String> get guestId => $composableBuilder(
    column: $table.guestId,
    builder: (column) => ColumnFilters(column),
  );

  ColumnWithTypeConverterFilters<LocalDate, LocalDate, String> get firstVisit =>
      $composableBuilder(
        column: $table.firstVisit,
        builder: (column) => ColumnWithTypeConverterFilters(column),
      );

  ColumnWithTypeConverterFilters<LocalDate, LocalDate, String> get lastVisit =>
      $composableBuilder(
        column: $table.lastVisit,
        builder: (column) => ColumnWithTypeConverterFilters(column),
      );

  ColumnFilters<int> get visits => $composableBuilder(
    column: $table.visits,
    builder: (column) => ColumnFilters(column),
  );
}

class $$GuestEntriesTableOrderingComposer
    extends Composer<_$AppDatabase, $GuestEntriesTable> {
  $$GuestEntriesTableOrderingComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  ColumnOrderings<String> get guestId => $composableBuilder(
    column: $table.guestId,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get firstVisit => $composableBuilder(
    column: $table.firstVisit,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get lastVisit => $composableBuilder(
    column: $table.lastVisit,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<int> get visits => $composableBuilder(
    column: $table.visits,
    builder: (column) => ColumnOrderings(column),
  );
}

class $$GuestEntriesTableAnnotationComposer
    extends Composer<_$AppDatabase, $GuestEntriesTable> {
  $$GuestEntriesTableAnnotationComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  GeneratedColumn<String> get guestId =>
      $composableBuilder(column: $table.guestId, builder: (column) => column);

  GeneratedColumnWithTypeConverter<LocalDate, String> get firstVisit =>
      $composableBuilder(
        column: $table.firstVisit,
        builder: (column) => column,
      );

  GeneratedColumnWithTypeConverter<LocalDate, String> get lastVisit =>
      $composableBuilder(column: $table.lastVisit, builder: (column) => column);

  GeneratedColumn<int> get visits =>
      $composableBuilder(column: $table.visits, builder: (column) => column);
}

class $$GuestEntriesTableTableManager
    extends
        RootTableManager<
          _$AppDatabase,
          $GuestEntriesTable,
          GuestEntryRow,
          $$GuestEntriesTableFilterComposer,
          $$GuestEntriesTableOrderingComposer,
          $$GuestEntriesTableAnnotationComposer,
          $$GuestEntriesTableCreateCompanionBuilder,
          $$GuestEntriesTableUpdateCompanionBuilder,
          (
            GuestEntryRow,
            BaseReferences<_$AppDatabase, $GuestEntriesTable, GuestEntryRow>,
          ),
          GuestEntryRow,
          PrefetchHooks Function()
        > {
  $$GuestEntriesTableTableManager(_$AppDatabase db, $GuestEntriesTable table)
    : super(
        TableManagerState(
          db: db,
          table: table,
          createFilteringComposer: () =>
              $$GuestEntriesTableFilterComposer($db: db, $table: table),
          createOrderingComposer: () =>
              $$GuestEntriesTableOrderingComposer($db: db, $table: table),
          createComputedFieldComposer: () =>
              $$GuestEntriesTableAnnotationComposer($db: db, $table: table),
          updateCompanionCallback:
              ({
                Value<String> guestId = const Value.absent(),
                Value<LocalDate> firstVisit = const Value.absent(),
                Value<LocalDate> lastVisit = const Value.absent(),
                Value<int> visits = const Value.absent(),
                Value<int> rowid = const Value.absent(),
              }) => GuestEntriesCompanion(
                guestId: guestId,
                firstVisit: firstVisit,
                lastVisit: lastVisit,
                visits: visits,
                rowid: rowid,
              ),
          createCompanionCallback:
              ({
                required String guestId,
                required LocalDate firstVisit,
                required LocalDate lastVisit,
                required int visits,
                Value<int> rowid = const Value.absent(),
              }) => GuestEntriesCompanion.insert(
                guestId: guestId,
                firstVisit: firstVisit,
                lastVisit: lastVisit,
                visits: visits,
                rowid: rowid,
              ),
          withReferenceMapper: (p0) => p0
              .map(
                (e) => (
                  e.readTable<$GuestEntriesTable, GuestEntryRow>(table),
                  BaseReferences<
                    _$AppDatabase,
                    $GuestEntriesTable,
                    GuestEntryRow
                  >(db, table, e),
                ),
              )
              .toList(),
          prefetchHooksCallback: null,
        ),
      );
}

typedef $$GuestEntriesTableProcessedTableManager =
    ProcessedTableManager<
      _$AppDatabase,
      $GuestEntriesTable,
      GuestEntryRow,
      $$GuestEntriesTableFilterComposer,
      $$GuestEntriesTableOrderingComposer,
      $$GuestEntriesTableAnnotationComposer,
      $$GuestEntriesTableCreateCompanionBuilder,
      $$GuestEntriesTableUpdateCompanionBuilder,
      (
        GuestEntryRow,
        BaseReferences<_$AppDatabase, $GuestEntriesTable, GuestEntryRow>,
      ),
      GuestEntryRow,
      PrefetchHooks Function()
    >;
typedef $$DailyQuestsTableCreateCompanionBuilder =
    DailyQuestsCompanion Function({
      required String id,
      required LocalDate date,
      required QuestKind kind,
      required int target,
      required int reward,
      required int progress,
      Value<DateTime?> claimedAt,
      Value<int> rowid,
    });
typedef $$DailyQuestsTableUpdateCompanionBuilder =
    DailyQuestsCompanion Function({
      Value<String> id,
      Value<LocalDate> date,
      Value<QuestKind> kind,
      Value<int> target,
      Value<int> reward,
      Value<int> progress,
      Value<DateTime?> claimedAt,
      Value<int> rowid,
    });

class $$DailyQuestsTableFilterComposer
    extends Composer<_$AppDatabase, $DailyQuestsTable> {
  $$DailyQuestsTableFilterComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  ColumnFilters<String> get id => $composableBuilder(
    column: $table.id,
    builder: (column) => ColumnFilters(column),
  );

  ColumnWithTypeConverterFilters<LocalDate, LocalDate, String> get date =>
      $composableBuilder(
        column: $table.date,
        builder: (column) => ColumnWithTypeConverterFilters(column),
      );

  ColumnWithTypeConverterFilters<QuestKind, QuestKind, String> get kind =>
      $composableBuilder(
        column: $table.kind,
        builder: (column) => ColumnWithTypeConverterFilters(column),
      );

  ColumnFilters<int> get target => $composableBuilder(
    column: $table.target,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<int> get reward => $composableBuilder(
    column: $table.reward,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<int> get progress => $composableBuilder(
    column: $table.progress,
    builder: (column) => ColumnFilters(column),
  );

  ColumnWithTypeConverterFilters<DateTime?, DateTime, int> get claimedAt =>
      $composableBuilder(
        column: $table.claimedAt,
        builder: (column) => ColumnWithTypeConverterFilters(column),
      );
}

class $$DailyQuestsTableOrderingComposer
    extends Composer<_$AppDatabase, $DailyQuestsTable> {
  $$DailyQuestsTableOrderingComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  ColumnOrderings<String> get id => $composableBuilder(
    column: $table.id,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get date => $composableBuilder(
    column: $table.date,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get kind => $composableBuilder(
    column: $table.kind,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<int> get target => $composableBuilder(
    column: $table.target,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<int> get reward => $composableBuilder(
    column: $table.reward,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<int> get progress => $composableBuilder(
    column: $table.progress,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<int> get claimedAt => $composableBuilder(
    column: $table.claimedAt,
    builder: (column) => ColumnOrderings(column),
  );
}

class $$DailyQuestsTableAnnotationComposer
    extends Composer<_$AppDatabase, $DailyQuestsTable> {
  $$DailyQuestsTableAnnotationComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  GeneratedColumn<String> get id =>
      $composableBuilder(column: $table.id, builder: (column) => column);

  GeneratedColumnWithTypeConverter<LocalDate, String> get date =>
      $composableBuilder(column: $table.date, builder: (column) => column);

  GeneratedColumnWithTypeConverter<QuestKind, String> get kind =>
      $composableBuilder(column: $table.kind, builder: (column) => column);

  GeneratedColumn<int> get target =>
      $composableBuilder(column: $table.target, builder: (column) => column);

  GeneratedColumn<int> get reward =>
      $composableBuilder(column: $table.reward, builder: (column) => column);

  GeneratedColumn<int> get progress =>
      $composableBuilder(column: $table.progress, builder: (column) => column);

  GeneratedColumnWithTypeConverter<DateTime?, int> get claimedAt =>
      $composableBuilder(column: $table.claimedAt, builder: (column) => column);
}

class $$DailyQuestsTableTableManager
    extends
        RootTableManager<
          _$AppDatabase,
          $DailyQuestsTable,
          DailyQuestRow,
          $$DailyQuestsTableFilterComposer,
          $$DailyQuestsTableOrderingComposer,
          $$DailyQuestsTableAnnotationComposer,
          $$DailyQuestsTableCreateCompanionBuilder,
          $$DailyQuestsTableUpdateCompanionBuilder,
          (
            DailyQuestRow,
            BaseReferences<_$AppDatabase, $DailyQuestsTable, DailyQuestRow>,
          ),
          DailyQuestRow,
          PrefetchHooks Function()
        > {
  $$DailyQuestsTableTableManager(_$AppDatabase db, $DailyQuestsTable table)
    : super(
        TableManagerState(
          db: db,
          table: table,
          createFilteringComposer: () =>
              $$DailyQuestsTableFilterComposer($db: db, $table: table),
          createOrderingComposer: () =>
              $$DailyQuestsTableOrderingComposer($db: db, $table: table),
          createComputedFieldComposer: () =>
              $$DailyQuestsTableAnnotationComposer($db: db, $table: table),
          updateCompanionCallback:
              ({
                Value<String> id = const Value.absent(),
                Value<LocalDate> date = const Value.absent(),
                Value<QuestKind> kind = const Value.absent(),
                Value<int> target = const Value.absent(),
                Value<int> reward = const Value.absent(),
                Value<int> progress = const Value.absent(),
                Value<DateTime?> claimedAt = const Value.absent(),
                Value<int> rowid = const Value.absent(),
              }) => DailyQuestsCompanion(
                id: id,
                date: date,
                kind: kind,
                target: target,
                reward: reward,
                progress: progress,
                claimedAt: claimedAt,
                rowid: rowid,
              ),
          createCompanionCallback:
              ({
                required String id,
                required LocalDate date,
                required QuestKind kind,
                required int target,
                required int reward,
                required int progress,
                Value<DateTime?> claimedAt = const Value.absent(),
                Value<int> rowid = const Value.absent(),
              }) => DailyQuestsCompanion.insert(
                id: id,
                date: date,
                kind: kind,
                target: target,
                reward: reward,
                progress: progress,
                claimedAt: claimedAt,
                rowid: rowid,
              ),
          withReferenceMapper: (p0) => p0
              .map(
                (e) => (
                  e.readTable<$DailyQuestsTable, DailyQuestRow>(table),
                  BaseReferences<
                    _$AppDatabase,
                    $DailyQuestsTable,
                    DailyQuestRow
                  >(db, table, e),
                ),
              )
              .toList(),
          prefetchHooksCallback: null,
        ),
      );
}

typedef $$DailyQuestsTableProcessedTableManager =
    ProcessedTableManager<
      _$AppDatabase,
      $DailyQuestsTable,
      DailyQuestRow,
      $$DailyQuestsTableFilterComposer,
      $$DailyQuestsTableOrderingComposer,
      $$DailyQuestsTableAnnotationComposer,
      $$DailyQuestsTableCreateCompanionBuilder,
      $$DailyQuestsTableUpdateCompanionBuilder,
      (
        DailyQuestRow,
        BaseReferences<_$AppDatabase, $DailyQuestsTable, DailyQuestRow>,
      ),
      DailyQuestRow,
      PrefetchHooks Function()
    >;
typedef $$SoundClipsTableCreateCompanionBuilder = SoundClipsCompanion Function({
  required String id,
  required String nightId,
  required SoundKind kind,
  required DateTime startedAt,
  required Duration length,
  required String fileName,
  Value<String?> transcript,
  Value<int> rowid,
});
typedef $$SoundClipsTableUpdateCompanionBuilder = SoundClipsCompanion Function({
  Value<String> id,
  Value<String> nightId,
  Value<SoundKind> kind,
  Value<DateTime> startedAt,
  Value<Duration> length,
  Value<String> fileName,
  Value<String?> transcript,
  Value<int> rowid,
});

class $$SoundClipsTableFilterComposer
    extends Composer<_$AppDatabase, $SoundClipsTable> {
  $$SoundClipsTableFilterComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  ColumnFilters<String> get id => $composableBuilder(
    column: $table.id,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get nightId => $composableBuilder(
    column: $table.nightId,
    builder: (column) => ColumnFilters(column),
  );

  ColumnWithTypeConverterFilters<SoundKind, SoundKind, String> get kind =>
      $composableBuilder(
        column: $table.kind,
        builder: (column) => ColumnWithTypeConverterFilters(column),
      );

  ColumnWithTypeConverterFilters<DateTime, DateTime, int> get startedAt =>
      $composableBuilder(
        column: $table.startedAt,
        builder: (column) => ColumnWithTypeConverterFilters(column),
      );

  ColumnWithTypeConverterFilters<Duration, Duration, int> get length =>
      $composableBuilder(
        column: $table.length,
        builder: (column) => ColumnWithTypeConverterFilters(column),
      );

  ColumnFilters<String> get fileName => $composableBuilder(
    column: $table.fileName,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get transcript => $composableBuilder(
    column: $table.transcript,
    builder: (column) => ColumnFilters(column),
  );
}

class $$SoundClipsTableOrderingComposer
    extends Composer<_$AppDatabase, $SoundClipsTable> {
  $$SoundClipsTableOrderingComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  ColumnOrderings<String> get id => $composableBuilder(
    column: $table.id,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get nightId => $composableBuilder(
    column: $table.nightId,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get kind => $composableBuilder(
    column: $table.kind,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<int> get startedAt => $composableBuilder(
    column: $table.startedAt,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<int> get length => $composableBuilder(
    column: $table.length,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get fileName => $composableBuilder(
    column: $table.fileName,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get transcript => $composableBuilder(
    column: $table.transcript,
    builder: (column) => ColumnOrderings(column),
  );
}

class $$SoundClipsTableAnnotationComposer
    extends Composer<_$AppDatabase, $SoundClipsTable> {
  $$SoundClipsTableAnnotationComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  GeneratedColumn<String> get id =>
      $composableBuilder(column: $table.id, builder: (column) => column);

  GeneratedColumn<String> get nightId =>
      $composableBuilder(column: $table.nightId, builder: (column) => column);

  GeneratedColumnWithTypeConverter<SoundKind, String> get kind =>
      $composableBuilder(column: $table.kind, builder: (column) => column);

  GeneratedColumnWithTypeConverter<DateTime, int> get startedAt =>
      $composableBuilder(column: $table.startedAt, builder: (column) => column);

  GeneratedColumnWithTypeConverter<Duration, int> get length =>
      $composableBuilder(column: $table.length, builder: (column) => column);

  GeneratedColumn<String> get fileName =>
      $composableBuilder(column: $table.fileName, builder: (column) => column);

  GeneratedColumn<String> get transcript => $composableBuilder(
    column: $table.transcript,
    builder: (column) => column,
  );
}

class $$SoundClipsTableTableManager
    extends
        RootTableManager<
          _$AppDatabase,
          $SoundClipsTable,
          SoundClipRow,
          $$SoundClipsTableFilterComposer,
          $$SoundClipsTableOrderingComposer,
          $$SoundClipsTableAnnotationComposer,
          $$SoundClipsTableCreateCompanionBuilder,
          $$SoundClipsTableUpdateCompanionBuilder,
          (
            SoundClipRow,
            BaseReferences<_$AppDatabase, $SoundClipsTable, SoundClipRow>,
          ),
          SoundClipRow,
          PrefetchHooks Function()
        > {
  $$SoundClipsTableTableManager(_$AppDatabase db, $SoundClipsTable table)
    : super(
        TableManagerState(
          db: db,
          table: table,
          createFilteringComposer: () =>
              $$SoundClipsTableFilterComposer($db: db, $table: table),
          createOrderingComposer: () =>
              $$SoundClipsTableOrderingComposer($db: db, $table: table),
          createComputedFieldComposer: () =>
              $$SoundClipsTableAnnotationComposer($db: db, $table: table),
          updateCompanionCallback:
              ({
                Value<String> id = const Value.absent(),
                Value<String> nightId = const Value.absent(),
                Value<SoundKind> kind = const Value.absent(),
                Value<DateTime> startedAt = const Value.absent(),
                Value<Duration> length = const Value.absent(),
                Value<String> fileName = const Value.absent(),
                Value<String?> transcript = const Value.absent(),
                Value<int> rowid = const Value.absent(),
              }) => SoundClipsCompanion(
                id: id,
                nightId: nightId,
                kind: kind,
                startedAt: startedAt,
                length: length,
                fileName: fileName,
                transcript: transcript,
                rowid: rowid,
              ),
          createCompanionCallback:
              ({
                required String id,
                required String nightId,
                required SoundKind kind,
                required DateTime startedAt,
                required Duration length,
                required String fileName,
                Value<String?> transcript = const Value.absent(),
                Value<int> rowid = const Value.absent(),
              }) => SoundClipsCompanion.insert(
                id: id,
                nightId: nightId,
                kind: kind,
                startedAt: startedAt,
                length: length,
                fileName: fileName,
                transcript: transcript,
                rowid: rowid,
              ),
          withReferenceMapper: (p0) => p0
              .map(
                (e) => (
                  e.readTable<$SoundClipsTable, SoundClipRow>(table),
                  BaseReferences<_$AppDatabase, $SoundClipsTable, SoundClipRow>(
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

typedef $$SoundClipsTableProcessedTableManager =
    ProcessedTableManager<
      _$AppDatabase,
      $SoundClipsTable,
      SoundClipRow,
      $$SoundClipsTableFilterComposer,
      $$SoundClipsTableOrderingComposer,
      $$SoundClipsTableAnnotationComposer,
      $$SoundClipsTableCreateCompanionBuilder,
      $$SoundClipsTableUpdateCompanionBuilder,
      (
        SoundClipRow,
        BaseReferences<_$AppDatabase, $SoundClipsTable, SoundClipRow>,
      ),
      SoundClipRow,
      PrefetchHooks Function()
    >;
typedef $$StoreChecksTableCreateCompanionBuilder =
    StoreChecksCompanion Function({
      Value<int> id,
      required DateTime checkedAt,
      Value<PlanKind?> plan,
      Value<DateTime?> expiresAt,
    });
typedef $$StoreChecksTableUpdateCompanionBuilder =
    StoreChecksCompanion Function({
      Value<int> id,
      Value<DateTime> checkedAt,
      Value<PlanKind?> plan,
      Value<DateTime?> expiresAt,
    });

class $$StoreChecksTableFilterComposer
    extends Composer<_$AppDatabase, $StoreChecksTable> {
  $$StoreChecksTableFilterComposer({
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

  ColumnWithTypeConverterFilters<DateTime, DateTime, int> get checkedAt =>
      $composableBuilder(
        column: $table.checkedAt,
        builder: (column) => ColumnWithTypeConverterFilters(column),
      );

  ColumnWithTypeConverterFilters<PlanKind?, PlanKind, String> get plan =>
      $composableBuilder(
        column: $table.plan,
        builder: (column) => ColumnWithTypeConverterFilters(column),
      );

  ColumnWithTypeConverterFilters<DateTime?, DateTime, int> get expiresAt =>
      $composableBuilder(
        column: $table.expiresAt,
        builder: (column) => ColumnWithTypeConverterFilters(column),
      );
}

class $$StoreChecksTableOrderingComposer
    extends Composer<_$AppDatabase, $StoreChecksTable> {
  $$StoreChecksTableOrderingComposer({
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

  ColumnOrderings<int> get checkedAt => $composableBuilder(
    column: $table.checkedAt,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get plan => $composableBuilder(
    column: $table.plan,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<int> get expiresAt => $composableBuilder(
    column: $table.expiresAt,
    builder: (column) => ColumnOrderings(column),
  );
}

class $$StoreChecksTableAnnotationComposer
    extends Composer<_$AppDatabase, $StoreChecksTable> {
  $$StoreChecksTableAnnotationComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  GeneratedColumn<int> get id =>
      $composableBuilder(column: $table.id, builder: (column) => column);

  GeneratedColumnWithTypeConverter<DateTime, int> get checkedAt =>
      $composableBuilder(column: $table.checkedAt, builder: (column) => column);

  GeneratedColumnWithTypeConverter<PlanKind?, String> get plan =>
      $composableBuilder(column: $table.plan, builder: (column) => column);

  GeneratedColumnWithTypeConverter<DateTime?, int> get expiresAt =>
      $composableBuilder(column: $table.expiresAt, builder: (column) => column);
}

class $$StoreChecksTableTableManager
    extends
        RootTableManager<
          _$AppDatabase,
          $StoreChecksTable,
          StoreCheckRow,
          $$StoreChecksTableFilterComposer,
          $$StoreChecksTableOrderingComposer,
          $$StoreChecksTableAnnotationComposer,
          $$StoreChecksTableCreateCompanionBuilder,
          $$StoreChecksTableUpdateCompanionBuilder,
          (
            StoreCheckRow,
            BaseReferences<_$AppDatabase, $StoreChecksTable, StoreCheckRow>,
          ),
          StoreCheckRow,
          PrefetchHooks Function()
        > {
  $$StoreChecksTableTableManager(_$AppDatabase db, $StoreChecksTable table)
    : super(
        TableManagerState(
          db: db,
          table: table,
          createFilteringComposer: () =>
              $$StoreChecksTableFilterComposer($db: db, $table: table),
          createOrderingComposer: () =>
              $$StoreChecksTableOrderingComposer($db: db, $table: table),
          createComputedFieldComposer: () =>
              $$StoreChecksTableAnnotationComposer($db: db, $table: table),
          updateCompanionCallback:
              ({
                Value<int> id = const Value.absent(),
                Value<DateTime> checkedAt = const Value.absent(),
                Value<PlanKind?> plan = const Value.absent(),
                Value<DateTime?> expiresAt = const Value.absent(),
              }) => StoreChecksCompanion(
                id: id,
                checkedAt: checkedAt,
                plan: plan,
                expiresAt: expiresAt,
              ),
          createCompanionCallback:
              ({
                Value<int> id = const Value.absent(),
                required DateTime checkedAt,
                Value<PlanKind?> plan = const Value.absent(),
                Value<DateTime?> expiresAt = const Value.absent(),
              }) => StoreChecksCompanion.insert(
                id: id,
                checkedAt: checkedAt,
                plan: plan,
                expiresAt: expiresAt,
              ),
          withReferenceMapper: (p0) => p0
              .map(
                (e) => (
                  e.readTable<$StoreChecksTable, StoreCheckRow>(table),
                  BaseReferences<
                    _$AppDatabase,
                    $StoreChecksTable,
                    StoreCheckRow
                  >(db, table, e),
                ),
              )
              .toList(),
          prefetchHooksCallback: null,
        ),
      );
}

typedef $$StoreChecksTableProcessedTableManager =
    ProcessedTableManager<
      _$AppDatabase,
      $StoreChecksTable,
      StoreCheckRow,
      $$StoreChecksTableFilterComposer,
      $$StoreChecksTableOrderingComposer,
      $$StoreChecksTableAnnotationComposer,
      $$StoreChecksTableCreateCompanionBuilder,
      $$StoreChecksTableUpdateCompanionBuilder,
      (
        StoreCheckRow,
        BaseReferences<_$AppDatabase, $StoreChecksTable, StoreCheckRow>,
      ),
      StoreCheckRow,
      PrefetchHooks Function()
    >;
typedef $$OwnedPacksTableCreateCompanionBuilder = OwnedPacksCompanion Function({
  required String packId,
  Value<int> rowid,
});
typedef $$OwnedPacksTableUpdateCompanionBuilder = OwnedPacksCompanion Function({
  Value<String> packId,
  Value<int> rowid,
});

class $$OwnedPacksTableFilterComposer
    extends Composer<_$AppDatabase, $OwnedPacksTable> {
  $$OwnedPacksTableFilterComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  ColumnFilters<String> get packId => $composableBuilder(
    column: $table.packId,
    builder: (column) => ColumnFilters(column),
  );
}

class $$OwnedPacksTableOrderingComposer
    extends Composer<_$AppDatabase, $OwnedPacksTable> {
  $$OwnedPacksTableOrderingComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  ColumnOrderings<String> get packId => $composableBuilder(
    column: $table.packId,
    builder: (column) => ColumnOrderings(column),
  );
}

class $$OwnedPacksTableAnnotationComposer
    extends Composer<_$AppDatabase, $OwnedPacksTable> {
  $$OwnedPacksTableAnnotationComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  GeneratedColumn<String> get packId =>
      $composableBuilder(column: $table.packId, builder: (column) => column);
}

class $$OwnedPacksTableTableManager
    extends
        RootTableManager<
          _$AppDatabase,
          $OwnedPacksTable,
          OwnedPackRow,
          $$OwnedPacksTableFilterComposer,
          $$OwnedPacksTableOrderingComposer,
          $$OwnedPacksTableAnnotationComposer,
          $$OwnedPacksTableCreateCompanionBuilder,
          $$OwnedPacksTableUpdateCompanionBuilder,
          (
            OwnedPackRow,
            BaseReferences<_$AppDatabase, $OwnedPacksTable, OwnedPackRow>,
          ),
          OwnedPackRow,
          PrefetchHooks Function()
        > {
  $$OwnedPacksTableTableManager(_$AppDatabase db, $OwnedPacksTable table)
    : super(
        TableManagerState(
          db: db,
          table: table,
          createFilteringComposer: () =>
              $$OwnedPacksTableFilterComposer($db: db, $table: table),
          createOrderingComposer: () =>
              $$OwnedPacksTableOrderingComposer($db: db, $table: table),
          createComputedFieldComposer: () =>
              $$OwnedPacksTableAnnotationComposer($db: db, $table: table),
          updateCompanionCallback: ({
            Value<String> packId = const Value.absent(),
            Value<int> rowid = const Value.absent(),
          }) => OwnedPacksCompanion(packId: packId, rowid: rowid),
          createCompanionCallback: ({
            required String packId,
            Value<int> rowid = const Value.absent(),
          }) => OwnedPacksCompanion.insert(packId: packId, rowid: rowid),
          withReferenceMapper: (p0) => p0
              .map(
                (e) => (
                  e.readTable<$OwnedPacksTable, OwnedPackRow>(table),
                  BaseReferences<_$AppDatabase, $OwnedPacksTable, OwnedPackRow>(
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

typedef $$OwnedPacksTableProcessedTableManager =
    ProcessedTableManager<
      _$AppDatabase,
      $OwnedPacksTable,
      OwnedPackRow,
      $$OwnedPacksTableFilterComposer,
      $$OwnedPacksTableOrderingComposer,
      $$OwnedPacksTableAnnotationComposer,
      $$OwnedPacksTableCreateCompanionBuilder,
      $$OwnedPacksTableUpdateCompanionBuilder,
      (
        OwnedPackRow,
        BaseReferences<_$AppDatabase, $OwnedPacksTable, OwnedPackRow>,
      ),
      OwnedPackRow,
      PrefetchHooks Function()
    >;
typedef $$OutboxEntriesTableCreateCompanionBuilder =
    OutboxEntriesCompanion Function({
      Value<int> id,
      required String topic,
      required String key,
      required String payload,
      required DateTime createdAt,
      Value<int> attempts,
      Value<DateTime?> retryAt,
    });
typedef $$OutboxEntriesTableUpdateCompanionBuilder =
    OutboxEntriesCompanion Function({
      Value<int> id,
      Value<String> topic,
      Value<String> key,
      Value<String> payload,
      Value<DateTime> createdAt,
      Value<int> attempts,
      Value<DateTime?> retryAt,
    });

class $$OutboxEntriesTableFilterComposer
    extends Composer<_$AppDatabase, $OutboxEntriesTable> {
  $$OutboxEntriesTableFilterComposer({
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

  ColumnFilters<String> get topic => $composableBuilder(
    column: $table.topic,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get key => $composableBuilder(
    column: $table.key,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get payload => $composableBuilder(
    column: $table.payload,
    builder: (column) => ColumnFilters(column),
  );

  ColumnWithTypeConverterFilters<DateTime, DateTime, int> get createdAt =>
      $composableBuilder(
        column: $table.createdAt,
        builder: (column) => ColumnWithTypeConverterFilters(column),
      );

  ColumnFilters<int> get attempts => $composableBuilder(
    column: $table.attempts,
    builder: (column) => ColumnFilters(column),
  );

  ColumnWithTypeConverterFilters<DateTime?, DateTime, int> get retryAt =>
      $composableBuilder(
        column: $table.retryAt,
        builder: (column) => ColumnWithTypeConverterFilters(column),
      );
}

class $$OutboxEntriesTableOrderingComposer
    extends Composer<_$AppDatabase, $OutboxEntriesTable> {
  $$OutboxEntriesTableOrderingComposer({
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

  ColumnOrderings<String> get topic => $composableBuilder(
    column: $table.topic,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get key => $composableBuilder(
    column: $table.key,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get payload => $composableBuilder(
    column: $table.payload,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<int> get createdAt => $composableBuilder(
    column: $table.createdAt,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<int> get attempts => $composableBuilder(
    column: $table.attempts,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<int> get retryAt => $composableBuilder(
    column: $table.retryAt,
    builder: (column) => ColumnOrderings(column),
  );
}

class $$OutboxEntriesTableAnnotationComposer
    extends Composer<_$AppDatabase, $OutboxEntriesTable> {
  $$OutboxEntriesTableAnnotationComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  GeneratedColumn<int> get id =>
      $composableBuilder(column: $table.id, builder: (column) => column);

  GeneratedColumn<String> get topic =>
      $composableBuilder(column: $table.topic, builder: (column) => column);

  GeneratedColumn<String> get key =>
      $composableBuilder(column: $table.key, builder: (column) => column);

  GeneratedColumn<String> get payload =>
      $composableBuilder(column: $table.payload, builder: (column) => column);

  GeneratedColumnWithTypeConverter<DateTime, int> get createdAt =>
      $composableBuilder(column: $table.createdAt, builder: (column) => column);

  GeneratedColumn<int> get attempts =>
      $composableBuilder(column: $table.attempts, builder: (column) => column);

  GeneratedColumnWithTypeConverter<DateTime?, int> get retryAt =>
      $composableBuilder(column: $table.retryAt, builder: (column) => column);
}

class $$OutboxEntriesTableTableManager
    extends
        RootTableManager<
          _$AppDatabase,
          $OutboxEntriesTable,
          OutboxRow,
          $$OutboxEntriesTableFilterComposer,
          $$OutboxEntriesTableOrderingComposer,
          $$OutboxEntriesTableAnnotationComposer,
          $$OutboxEntriesTableCreateCompanionBuilder,
          $$OutboxEntriesTableUpdateCompanionBuilder,
          (
            OutboxRow,
            BaseReferences<_$AppDatabase, $OutboxEntriesTable, OutboxRow>,
          ),
          OutboxRow,
          PrefetchHooks Function()
        > {
  $$OutboxEntriesTableTableManager(_$AppDatabase db, $OutboxEntriesTable table)
    : super(
        TableManagerState(
          db: db,
          table: table,
          createFilteringComposer: () =>
              $$OutboxEntriesTableFilterComposer($db: db, $table: table),
          createOrderingComposer: () =>
              $$OutboxEntriesTableOrderingComposer($db: db, $table: table),
          createComputedFieldComposer: () =>
              $$OutboxEntriesTableAnnotationComposer($db: db, $table: table),
          updateCompanionCallback:
              ({
                Value<int> id = const Value.absent(),
                Value<String> topic = const Value.absent(),
                Value<String> key = const Value.absent(),
                Value<String> payload = const Value.absent(),
                Value<DateTime> createdAt = const Value.absent(),
                Value<int> attempts = const Value.absent(),
                Value<DateTime?> retryAt = const Value.absent(),
              }) => OutboxEntriesCompanion(
                id: id,
                topic: topic,
                key: key,
                payload: payload,
                createdAt: createdAt,
                attempts: attempts,
                retryAt: retryAt,
              ),
          createCompanionCallback:
              ({
                Value<int> id = const Value.absent(),
                required String topic,
                required String key,
                required String payload,
                required DateTime createdAt,
                Value<int> attempts = const Value.absent(),
                Value<DateTime?> retryAt = const Value.absent(),
              }) => OutboxEntriesCompanion.insert(
                id: id,
                topic: topic,
                key: key,
                payload: payload,
                createdAt: createdAt,
                attempts: attempts,
                retryAt: retryAt,
              ),
          withReferenceMapper: (p0) => p0
              .map(
                (e) => (
                  e.readTable<$OutboxEntriesTable, OutboxRow>(table),
                  BaseReferences<_$AppDatabase, $OutboxEntriesTable, OutboxRow>(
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

typedef $$OutboxEntriesTableProcessedTableManager =
    ProcessedTableManager<
      _$AppDatabase,
      $OutboxEntriesTable,
      OutboxRow,
      $$OutboxEntriesTableFilterComposer,
      $$OutboxEntriesTableOrderingComposer,
      $$OutboxEntriesTableAnnotationComposer,
      $$OutboxEntriesTableCreateCompanionBuilder,
      $$OutboxEntriesTableUpdateCompanionBuilder,
      (
        OutboxRow,
        BaseReferences<_$AppDatabase, $OutboxEntriesTable, OutboxRow>,
      ),
      OutboxRow,
      PrefetchHooks Function()
    >;

class $AppDatabaseManager {
  final _$AppDatabase _db;
  $AppDatabaseManager(this._db);
  $$SleepPlansTableTableManager get sleepPlans =>
      $$SleepPlansTableTableManager(_db, _db.sleepPlans);
  $$NightsTableTableManager get nights =>
      $$NightsTableTableManager(_db, _db.nights);
  $$OpenStretchesTableTableManager get openStretches =>
      $$OpenStretchesTableTableManager(_db, _db.openStretches);
  $$NightEventsTableTableManager get nightEvents =>
      $$NightEventsTableTableManager(_db, _db.nightEvents);
  $$MonsterAttacksTableTableManager get monsterAttacks =>
      $$MonsterAttacksTableTableManager(_db, _db.monsterAttacks);
  $$NightResultsTableTableManager get nightResults =>
      $$NightResultsTableTableManager(_db, _db.nightResults);
  $$ArrivalsTableTableManager get arrivals =>
      $$ArrivalsTableTableManager(_db, _db.arrivals);
  $$InnsTableTableManager get inns => $$InnsTableTableManager(_db, _db.inns);
  $$AreasTableTableManager get areas =>
      $$AreasTableTableManager(_db, _db.areas);
  $$OwnedDecorationsTableTableManager get ownedDecorations =>
      $$OwnedDecorationsTableTableManager(_db, _db.ownedDecorations);
  $$CoinEntriesTableTableManager get coinEntries =>
      $$CoinEntriesTableTableManager(_db, _db.coinEntries);
  $$StreaksTableTableManager get streaks =>
      $$StreaksTableTableManager(_db, _db.streaks);
  $$GuestEntriesTableTableManager get guestEntries =>
      $$GuestEntriesTableTableManager(_db, _db.guestEntries);
  $$DailyQuestsTableTableManager get dailyQuests =>
      $$DailyQuestsTableTableManager(_db, _db.dailyQuests);
  $$SoundClipsTableTableManager get soundClips =>
      $$SoundClipsTableTableManager(_db, _db.soundClips);
  $$StoreChecksTableTableManager get storeChecks =>
      $$StoreChecksTableTableManager(_db, _db.storeChecks);
  $$OwnedPacksTableTableManager get ownedPacks =>
      $$OwnedPacksTableTableManager(_db, _db.ownedPacks);
  $$OutboxEntriesTableTableManager get outboxEntries =>
      $$OutboxEntriesTableTableManager(_db, _db.outboxEntries);
}
