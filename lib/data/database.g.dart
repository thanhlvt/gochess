// GENERATED CODE - DO NOT MODIFY BY HAND

part of 'database.dart';

// ignore_for_file: type=lint
class $GamesTable extends Games with TableInfo<$GamesTable, GameRow> {
  @override
  final GeneratedDatabase attachedDatabase;
  final String? _alias;
  $GamesTable(this.attachedDatabase, [this._alias]);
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
  static const VerificationMeta _boardSizeMeta = const VerificationMeta(
    'boardSize',
  );
  @override
  late final GeneratedColumn<int> boardSize = GeneratedColumn<int>(
    'board_size',
    aliasedName,
    false,
    type: DriftSqlType.int,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _gameModeMeta = const VerificationMeta(
    'gameMode',
  );
  @override
  late final GeneratedColumn<String> gameMode = GeneratedColumn<String>(
    'game_mode',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _humanColorMeta = const VerificationMeta(
    'humanColor',
  );
  @override
  late final GeneratedColumn<String> humanColor = GeneratedColumn<String>(
    'human_color',
    aliasedName,
    true,
    type: DriftSqlType.string,
    requiredDuringInsert: false,
  );
  static const VerificationMeta _komiMeta = const VerificationMeta('komi');
  @override
  late final GeneratedColumn<double> komi = GeneratedColumn<double>(
    'komi',
    aliasedName,
    false,
    type: DriftSqlType.double,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _handicapMeta = const VerificationMeta(
    'handicap',
  );
  @override
  late final GeneratedColumn<int> handicap = GeneratedColumn<int>(
    'handicap',
    aliasedName,
    false,
    type: DriftSqlType.int,
    requiredDuringInsert: false,
    defaultValue: const Constant(0),
  );
  static const VerificationMeta _scoringRuleMeta = const VerificationMeta(
    'scoringRule',
  );
  @override
  late final GeneratedColumn<String> scoringRule = GeneratedColumn<String>(
    'scoring_rule',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _statusMeta = const VerificationMeta('status');
  @override
  late final GeneratedColumn<String> status = GeneratedColumn<String>(
    'status',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _movesSgfMeta = const VerificationMeta(
    'movesSgf',
  );
  @override
  late final GeneratedColumn<String> movesSgf = GeneratedColumn<String>(
    'moves_sgf',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _resultMeta = const VerificationMeta('result');
  @override
  late final GeneratedColumn<String> result = GeneratedColumn<String>(
    'result',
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
    requiredDuringInsert: true,
  );
  static const VerificationMeta _updatedAtMeta = const VerificationMeta(
    'updatedAt',
  );
  @override
  late final GeneratedColumn<DateTime> updatedAt = GeneratedColumn<DateTime>(
    'updated_at',
    aliasedName,
    false,
    type: DriftSqlType.dateTime,
    requiredDuringInsert: true,
  );
  @override
  List<GeneratedColumn> get $columns => [
    id,
    boardSize,
    gameMode,
    humanColor,
    komi,
    handicap,
    scoringRule,
    status,
    movesSgf,
    result,
    createdAt,
    updatedAt,
  ];
  @override
  String get aliasedName => _alias ?? actualTableName;
  @override
  String get actualTableName => $name;
  static const String $name = 'games';
  @override
  VerificationContext validateIntegrity(
    Insertable<GameRow> instance, {
    bool isInserting = false,
  }) {
    final context = VerificationContext();
    final data = instance.toColumns(true);
    if (data.containsKey('id')) {
      context.handle(_idMeta, id.isAcceptableOrUnknown(data['id']!, _idMeta));
    }
    if (data.containsKey('board_size')) {
      context.handle(
        _boardSizeMeta,
        boardSize.isAcceptableOrUnknown(data['board_size']!, _boardSizeMeta),
      );
    } else if (isInserting) {
      context.missing(_boardSizeMeta);
    }
    if (data.containsKey('game_mode')) {
      context.handle(
        _gameModeMeta,
        gameMode.isAcceptableOrUnknown(data['game_mode']!, _gameModeMeta),
      );
    } else if (isInserting) {
      context.missing(_gameModeMeta);
    }
    if (data.containsKey('human_color')) {
      context.handle(
        _humanColorMeta,
        humanColor.isAcceptableOrUnknown(data['human_color']!, _humanColorMeta),
      );
    }
    if (data.containsKey('komi')) {
      context.handle(
        _komiMeta,
        komi.isAcceptableOrUnknown(data['komi']!, _komiMeta),
      );
    } else if (isInserting) {
      context.missing(_komiMeta);
    }
    if (data.containsKey('handicap')) {
      context.handle(
        _handicapMeta,
        handicap.isAcceptableOrUnknown(data['handicap']!, _handicapMeta),
      );
    }
    if (data.containsKey('scoring_rule')) {
      context.handle(
        _scoringRuleMeta,
        scoringRule.isAcceptableOrUnknown(
          data['scoring_rule']!,
          _scoringRuleMeta,
        ),
      );
    } else if (isInserting) {
      context.missing(_scoringRuleMeta);
    }
    if (data.containsKey('status')) {
      context.handle(
        _statusMeta,
        status.isAcceptableOrUnknown(data['status']!, _statusMeta),
      );
    } else if (isInserting) {
      context.missing(_statusMeta);
    }
    if (data.containsKey('moves_sgf')) {
      context.handle(
        _movesSgfMeta,
        movesSgf.isAcceptableOrUnknown(data['moves_sgf']!, _movesSgfMeta),
      );
    } else if (isInserting) {
      context.missing(_movesSgfMeta);
    }
    if (data.containsKey('result')) {
      context.handle(
        _resultMeta,
        result.isAcceptableOrUnknown(data['result']!, _resultMeta),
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
    if (data.containsKey('updated_at')) {
      context.handle(
        _updatedAtMeta,
        updatedAt.isAcceptableOrUnknown(data['updated_at']!, _updatedAtMeta),
      );
    } else if (isInserting) {
      context.missing(_updatedAtMeta);
    }
    return context;
  }

  @override
  Set<GeneratedColumn> get $primaryKey => {id};
  @override
  GameRow map(Map<String, dynamic> data, {String? tablePrefix}) {
    final effectivePrefix = tablePrefix != null ? '$tablePrefix.' : '';
    return GameRow(
      id: attachedDatabase.typeMapping.read(
        DriftSqlType.int,
        data['${effectivePrefix}id'],
      )!,
      boardSize: attachedDatabase.typeMapping.read(
        DriftSqlType.int,
        data['${effectivePrefix}board_size'],
      )!,
      gameMode: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}game_mode'],
      )!,
      humanColor: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}human_color'],
      ),
      komi: attachedDatabase.typeMapping.read(
        DriftSqlType.double,
        data['${effectivePrefix}komi'],
      )!,
      handicap: attachedDatabase.typeMapping.read(
        DriftSqlType.int,
        data['${effectivePrefix}handicap'],
      )!,
      scoringRule: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}scoring_rule'],
      )!,
      status: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}status'],
      )!,
      movesSgf: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}moves_sgf'],
      )!,
      result: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}result'],
      ),
      createdAt: attachedDatabase.typeMapping.read(
        DriftSqlType.dateTime,
        data['${effectivePrefix}created_at'],
      )!,
      updatedAt: attachedDatabase.typeMapping.read(
        DriftSqlType.dateTime,
        data['${effectivePrefix}updated_at'],
      )!,
    );
  }

  @override
  $GamesTable createAlias(String alias) {
    return $GamesTable(attachedDatabase, alias);
  }
}

class GameRow extends DataClass implements Insertable<GameRow> {
  final int id;
  final int boardSize;
  final String gameMode;
  final String? humanColor;
  final double komi;
  final int handicap;
  final String scoringRule;
  final String status;
  final String movesSgf;
  final String? result;
  final DateTime createdAt;
  final DateTime updatedAt;
  const GameRow({
    required this.id,
    required this.boardSize,
    required this.gameMode,
    this.humanColor,
    required this.komi,
    required this.handicap,
    required this.scoringRule,
    required this.status,
    required this.movesSgf,
    this.result,
    required this.createdAt,
    required this.updatedAt,
  });
  @override
  Map<String, Expression> toColumns(bool nullToAbsent) {
    final map = <String, Expression>{};
    map['id'] = Variable<int>(id);
    map['board_size'] = Variable<int>(boardSize);
    map['game_mode'] = Variable<String>(gameMode);
    if (!nullToAbsent || humanColor != null) {
      map['human_color'] = Variable<String>(humanColor);
    }
    map['komi'] = Variable<double>(komi);
    map['handicap'] = Variable<int>(handicap);
    map['scoring_rule'] = Variable<String>(scoringRule);
    map['status'] = Variable<String>(status);
    map['moves_sgf'] = Variable<String>(movesSgf);
    if (!nullToAbsent || result != null) {
      map['result'] = Variable<String>(result);
    }
    map['created_at'] = Variable<DateTime>(createdAt);
    map['updated_at'] = Variable<DateTime>(updatedAt);
    return map;
  }

  GamesCompanion toCompanion(bool nullToAbsent) {
    return GamesCompanion(
      id: Value(id),
      boardSize: Value(boardSize),
      gameMode: Value(gameMode),
      humanColor: humanColor == null && nullToAbsent
          ? const Value.absent()
          : Value(humanColor),
      komi: Value(komi),
      handicap: Value(handicap),
      scoringRule: Value(scoringRule),
      status: Value(status),
      movesSgf: Value(movesSgf),
      result: result == null && nullToAbsent
          ? const Value.absent()
          : Value(result),
      createdAt: Value(createdAt),
      updatedAt: Value(updatedAt),
    );
  }

  factory GameRow.fromJson(
    Map<String, dynamic> json, {
    ValueSerializer? serializer,
  }) {
    serializer ??= driftRuntimeOptions.defaultSerializer;
    return GameRow(
      id: serializer.fromJson<int>(json['id']),
      boardSize: serializer.fromJson<int>(json['boardSize']),
      gameMode: serializer.fromJson<String>(json['gameMode']),
      humanColor: serializer.fromJson<String?>(json['humanColor']),
      komi: serializer.fromJson<double>(json['komi']),
      handicap: serializer.fromJson<int>(json['handicap']),
      scoringRule: serializer.fromJson<String>(json['scoringRule']),
      status: serializer.fromJson<String>(json['status']),
      movesSgf: serializer.fromJson<String>(json['movesSgf']),
      result: serializer.fromJson<String?>(json['result']),
      createdAt: serializer.fromJson<DateTime>(json['createdAt']),
      updatedAt: serializer.fromJson<DateTime>(json['updatedAt']),
    );
  }
  @override
  Map<String, dynamic> toJson({ValueSerializer? serializer}) {
    serializer ??= driftRuntimeOptions.defaultSerializer;
    return <String, dynamic>{
      'id': serializer.toJson<int>(id),
      'boardSize': serializer.toJson<int>(boardSize),
      'gameMode': serializer.toJson<String>(gameMode),
      'humanColor': serializer.toJson<String?>(humanColor),
      'komi': serializer.toJson<double>(komi),
      'handicap': serializer.toJson<int>(handicap),
      'scoringRule': serializer.toJson<String>(scoringRule),
      'status': serializer.toJson<String>(status),
      'movesSgf': serializer.toJson<String>(movesSgf),
      'result': serializer.toJson<String?>(result),
      'createdAt': serializer.toJson<DateTime>(createdAt),
      'updatedAt': serializer.toJson<DateTime>(updatedAt),
    };
  }

  GameRow copyWith({
    int? id,
    int? boardSize,
    String? gameMode,
    Value<String?> humanColor = const Value.absent(),
    double? komi,
    int? handicap,
    String? scoringRule,
    String? status,
    String? movesSgf,
    Value<String?> result = const Value.absent(),
    DateTime? createdAt,
    DateTime? updatedAt,
  }) => GameRow(
    id: id ?? this.id,
    boardSize: boardSize ?? this.boardSize,
    gameMode: gameMode ?? this.gameMode,
    humanColor: humanColor.present ? humanColor.value : this.humanColor,
    komi: komi ?? this.komi,
    handicap: handicap ?? this.handicap,
    scoringRule: scoringRule ?? this.scoringRule,
    status: status ?? this.status,
    movesSgf: movesSgf ?? this.movesSgf,
    result: result.present ? result.value : this.result,
    createdAt: createdAt ?? this.createdAt,
    updatedAt: updatedAt ?? this.updatedAt,
  );
  GameRow copyWithCompanion(GamesCompanion data) {
    return GameRow(
      id: data.id.present ? data.id.value : this.id,
      boardSize: data.boardSize.present ? data.boardSize.value : this.boardSize,
      gameMode: data.gameMode.present ? data.gameMode.value : this.gameMode,
      humanColor: data.humanColor.present
          ? data.humanColor.value
          : this.humanColor,
      komi: data.komi.present ? data.komi.value : this.komi,
      handicap: data.handicap.present ? data.handicap.value : this.handicap,
      scoringRule: data.scoringRule.present
          ? data.scoringRule.value
          : this.scoringRule,
      status: data.status.present ? data.status.value : this.status,
      movesSgf: data.movesSgf.present ? data.movesSgf.value : this.movesSgf,
      result: data.result.present ? data.result.value : this.result,
      createdAt: data.createdAt.present ? data.createdAt.value : this.createdAt,
      updatedAt: data.updatedAt.present ? data.updatedAt.value : this.updatedAt,
    );
  }

  @override
  String toString() {
    return (StringBuffer('GameRow(')
          ..write('id: $id, ')
          ..write('boardSize: $boardSize, ')
          ..write('gameMode: $gameMode, ')
          ..write('humanColor: $humanColor, ')
          ..write('komi: $komi, ')
          ..write('handicap: $handicap, ')
          ..write('scoringRule: $scoringRule, ')
          ..write('status: $status, ')
          ..write('movesSgf: $movesSgf, ')
          ..write('result: $result, ')
          ..write('createdAt: $createdAt, ')
          ..write('updatedAt: $updatedAt')
          ..write(')'))
        .toString();
  }

  @override
  int get hashCode => Object.hash(
    id,
    boardSize,
    gameMode,
    humanColor,
    komi,
    handicap,
    scoringRule,
    status,
    movesSgf,
    result,
    createdAt,
    updatedAt,
  );
  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      (other is GameRow &&
          other.id == this.id &&
          other.boardSize == this.boardSize &&
          other.gameMode == this.gameMode &&
          other.humanColor == this.humanColor &&
          other.komi == this.komi &&
          other.handicap == this.handicap &&
          other.scoringRule == this.scoringRule &&
          other.status == this.status &&
          other.movesSgf == this.movesSgf &&
          other.result == this.result &&
          other.createdAt == this.createdAt &&
          other.updatedAt == this.updatedAt);
}

class GamesCompanion extends UpdateCompanion<GameRow> {
  final Value<int> id;
  final Value<int> boardSize;
  final Value<String> gameMode;
  final Value<String?> humanColor;
  final Value<double> komi;
  final Value<int> handicap;
  final Value<String> scoringRule;
  final Value<String> status;
  final Value<String> movesSgf;
  final Value<String?> result;
  final Value<DateTime> createdAt;
  final Value<DateTime> updatedAt;
  const GamesCompanion({
    this.id = const Value.absent(),
    this.boardSize = const Value.absent(),
    this.gameMode = const Value.absent(),
    this.humanColor = const Value.absent(),
    this.komi = const Value.absent(),
    this.handicap = const Value.absent(),
    this.scoringRule = const Value.absent(),
    this.status = const Value.absent(),
    this.movesSgf = const Value.absent(),
    this.result = const Value.absent(),
    this.createdAt = const Value.absent(),
    this.updatedAt = const Value.absent(),
  });
  GamesCompanion.insert({
    this.id = const Value.absent(),
    required int boardSize,
    required String gameMode,
    this.humanColor = const Value.absent(),
    required double komi,
    this.handicap = const Value.absent(),
    required String scoringRule,
    required String status,
    required String movesSgf,
    this.result = const Value.absent(),
    required DateTime createdAt,
    required DateTime updatedAt,
  }) : boardSize = Value(boardSize),
       gameMode = Value(gameMode),
       komi = Value(komi),
       scoringRule = Value(scoringRule),
       status = Value(status),
       movesSgf = Value(movesSgf),
       createdAt = Value(createdAt),
       updatedAt = Value(updatedAt);
  static Insertable<GameRow> custom({
    Expression<int>? id,
    Expression<int>? boardSize,
    Expression<String>? gameMode,
    Expression<String>? humanColor,
    Expression<double>? komi,
    Expression<int>? handicap,
    Expression<String>? scoringRule,
    Expression<String>? status,
    Expression<String>? movesSgf,
    Expression<String>? result,
    Expression<DateTime>? createdAt,
    Expression<DateTime>? updatedAt,
  }) {
    return RawValuesInsertable({
      if (id != null) 'id': id,
      if (boardSize != null) 'board_size': boardSize,
      if (gameMode != null) 'game_mode': gameMode,
      if (humanColor != null) 'human_color': humanColor,
      if (komi != null) 'komi': komi,
      if (handicap != null) 'handicap': handicap,
      if (scoringRule != null) 'scoring_rule': scoringRule,
      if (status != null) 'status': status,
      if (movesSgf != null) 'moves_sgf': movesSgf,
      if (result != null) 'result': result,
      if (createdAt != null) 'created_at': createdAt,
      if (updatedAt != null) 'updated_at': updatedAt,
    });
  }

  GamesCompanion copyWith({
    Value<int>? id,
    Value<int>? boardSize,
    Value<String>? gameMode,
    Value<String?>? humanColor,
    Value<double>? komi,
    Value<int>? handicap,
    Value<String>? scoringRule,
    Value<String>? status,
    Value<String>? movesSgf,
    Value<String?>? result,
    Value<DateTime>? createdAt,
    Value<DateTime>? updatedAt,
  }) {
    return GamesCompanion(
      id: id ?? this.id,
      boardSize: boardSize ?? this.boardSize,
      gameMode: gameMode ?? this.gameMode,
      humanColor: humanColor ?? this.humanColor,
      komi: komi ?? this.komi,
      handicap: handicap ?? this.handicap,
      scoringRule: scoringRule ?? this.scoringRule,
      status: status ?? this.status,
      movesSgf: movesSgf ?? this.movesSgf,
      result: result ?? this.result,
      createdAt: createdAt ?? this.createdAt,
      updatedAt: updatedAt ?? this.updatedAt,
    );
  }

  @override
  Map<String, Expression> toColumns(bool nullToAbsent) {
    final map = <String, Expression>{};
    if (id.present) {
      map['id'] = Variable<int>(id.value);
    }
    if (boardSize.present) {
      map['board_size'] = Variable<int>(boardSize.value);
    }
    if (gameMode.present) {
      map['game_mode'] = Variable<String>(gameMode.value);
    }
    if (humanColor.present) {
      map['human_color'] = Variable<String>(humanColor.value);
    }
    if (komi.present) {
      map['komi'] = Variable<double>(komi.value);
    }
    if (handicap.present) {
      map['handicap'] = Variable<int>(handicap.value);
    }
    if (scoringRule.present) {
      map['scoring_rule'] = Variable<String>(scoringRule.value);
    }
    if (status.present) {
      map['status'] = Variable<String>(status.value);
    }
    if (movesSgf.present) {
      map['moves_sgf'] = Variable<String>(movesSgf.value);
    }
    if (result.present) {
      map['result'] = Variable<String>(result.value);
    }
    if (createdAt.present) {
      map['created_at'] = Variable<DateTime>(createdAt.value);
    }
    if (updatedAt.present) {
      map['updated_at'] = Variable<DateTime>(updatedAt.value);
    }
    return map;
  }

  @override
  String toString() {
    return (StringBuffer('GamesCompanion(')
          ..write('id: $id, ')
          ..write('boardSize: $boardSize, ')
          ..write('gameMode: $gameMode, ')
          ..write('humanColor: $humanColor, ')
          ..write('komi: $komi, ')
          ..write('handicap: $handicap, ')
          ..write('scoringRule: $scoringRule, ')
          ..write('status: $status, ')
          ..write('movesSgf: $movesSgf, ')
          ..write('result: $result, ')
          ..write('createdAt: $createdAt, ')
          ..write('updatedAt: $updatedAt')
          ..write(')'))
        .toString();
  }
}

abstract class _$AppDatabase extends GeneratedDatabase {
  _$AppDatabase(QueryExecutor e) : super(e);
  $AppDatabaseManager get managers => $AppDatabaseManager(this);
  late final $GamesTable games = $GamesTable(this);
  @override
  Iterable<TableInfo<Table, Object?>> get allTables =>
      allSchemaEntities.whereType<TableInfo<Table, Object?>>();
  @override
  List<DatabaseSchemaEntity> get allSchemaEntities => [games];
}

typedef $$GamesTableCreateCompanionBuilder =
    GamesCompanion Function({
      Value<int> id,
      required int boardSize,
      required String gameMode,
      Value<String?> humanColor,
      required double komi,
      Value<int> handicap,
      required String scoringRule,
      required String status,
      required String movesSgf,
      Value<String?> result,
      required DateTime createdAt,
      required DateTime updatedAt,
    });
typedef $$GamesTableUpdateCompanionBuilder =
    GamesCompanion Function({
      Value<int> id,
      Value<int> boardSize,
      Value<String> gameMode,
      Value<String?> humanColor,
      Value<double> komi,
      Value<int> handicap,
      Value<String> scoringRule,
      Value<String> status,
      Value<String> movesSgf,
      Value<String?> result,
      Value<DateTime> createdAt,
      Value<DateTime> updatedAt,
    });

class $$GamesTableFilterComposer extends Composer<_$AppDatabase, $GamesTable> {
  $$GamesTableFilterComposer({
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

  ColumnFilters<int> get boardSize => $composableBuilder(
    column: $table.boardSize,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get gameMode => $composableBuilder(
    column: $table.gameMode,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get humanColor => $composableBuilder(
    column: $table.humanColor,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<double> get komi => $composableBuilder(
    column: $table.komi,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<int> get handicap => $composableBuilder(
    column: $table.handicap,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get scoringRule => $composableBuilder(
    column: $table.scoringRule,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get status => $composableBuilder(
    column: $table.status,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get movesSgf => $composableBuilder(
    column: $table.movesSgf,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get result => $composableBuilder(
    column: $table.result,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<DateTime> get createdAt => $composableBuilder(
    column: $table.createdAt,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<DateTime> get updatedAt => $composableBuilder(
    column: $table.updatedAt,
    builder: (column) => ColumnFilters(column),
  );
}

class $$GamesTableOrderingComposer
    extends Composer<_$AppDatabase, $GamesTable> {
  $$GamesTableOrderingComposer({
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

  ColumnOrderings<int> get boardSize => $composableBuilder(
    column: $table.boardSize,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get gameMode => $composableBuilder(
    column: $table.gameMode,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get humanColor => $composableBuilder(
    column: $table.humanColor,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<double> get komi => $composableBuilder(
    column: $table.komi,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<int> get handicap => $composableBuilder(
    column: $table.handicap,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get scoringRule => $composableBuilder(
    column: $table.scoringRule,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get status => $composableBuilder(
    column: $table.status,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get movesSgf => $composableBuilder(
    column: $table.movesSgf,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get result => $composableBuilder(
    column: $table.result,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<DateTime> get createdAt => $composableBuilder(
    column: $table.createdAt,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<DateTime> get updatedAt => $composableBuilder(
    column: $table.updatedAt,
    builder: (column) => ColumnOrderings(column),
  );
}

class $$GamesTableAnnotationComposer
    extends Composer<_$AppDatabase, $GamesTable> {
  $$GamesTableAnnotationComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  GeneratedColumn<int> get id =>
      $composableBuilder(column: $table.id, builder: (column) => column);

  GeneratedColumn<int> get boardSize =>
      $composableBuilder(column: $table.boardSize, builder: (column) => column);

  GeneratedColumn<String> get gameMode =>
      $composableBuilder(column: $table.gameMode, builder: (column) => column);

  GeneratedColumn<String> get humanColor => $composableBuilder(
    column: $table.humanColor,
    builder: (column) => column,
  );

  GeneratedColumn<double> get komi =>
      $composableBuilder(column: $table.komi, builder: (column) => column);

  GeneratedColumn<int> get handicap =>
      $composableBuilder(column: $table.handicap, builder: (column) => column);

  GeneratedColumn<String> get scoringRule => $composableBuilder(
    column: $table.scoringRule,
    builder: (column) => column,
  );

  GeneratedColumn<String> get status =>
      $composableBuilder(column: $table.status, builder: (column) => column);

  GeneratedColumn<String> get movesSgf =>
      $composableBuilder(column: $table.movesSgf, builder: (column) => column);

  GeneratedColumn<String> get result =>
      $composableBuilder(column: $table.result, builder: (column) => column);

  GeneratedColumn<DateTime> get createdAt =>
      $composableBuilder(column: $table.createdAt, builder: (column) => column);

  GeneratedColumn<DateTime> get updatedAt =>
      $composableBuilder(column: $table.updatedAt, builder: (column) => column);
}

class $$GamesTableTableManager
    extends
        RootTableManager<
          _$AppDatabase,
          $GamesTable,
          GameRow,
          $$GamesTableFilterComposer,
          $$GamesTableOrderingComposer,
          $$GamesTableAnnotationComposer,
          $$GamesTableCreateCompanionBuilder,
          $$GamesTableUpdateCompanionBuilder,
          (GameRow, BaseReferences<_$AppDatabase, $GamesTable, GameRow>),
          GameRow,
          PrefetchHooks Function()
        > {
  $$GamesTableTableManager(_$AppDatabase db, $GamesTable table)
    : super(
        TableManagerState(
          db: db,
          table: table,
          createFilteringComposer: () =>
              $$GamesTableFilterComposer($db: db, $table: table),
          createOrderingComposer: () =>
              $$GamesTableOrderingComposer($db: db, $table: table),
          createComputedFieldComposer: () =>
              $$GamesTableAnnotationComposer($db: db, $table: table),
          updateCompanionCallback:
              ({
                Value<int> id = const Value.absent(),
                Value<int> boardSize = const Value.absent(),
                Value<String> gameMode = const Value.absent(),
                Value<String?> humanColor = const Value.absent(),
                Value<double> komi = const Value.absent(),
                Value<int> handicap = const Value.absent(),
                Value<String> scoringRule = const Value.absent(),
                Value<String> status = const Value.absent(),
                Value<String> movesSgf = const Value.absent(),
                Value<String?> result = const Value.absent(),
                Value<DateTime> createdAt = const Value.absent(),
                Value<DateTime> updatedAt = const Value.absent(),
              }) => GamesCompanion(
                id: id,
                boardSize: boardSize,
                gameMode: gameMode,
                humanColor: humanColor,
                komi: komi,
                handicap: handicap,
                scoringRule: scoringRule,
                status: status,
                movesSgf: movesSgf,
                result: result,
                createdAt: createdAt,
                updatedAt: updatedAt,
              ),
          createCompanionCallback:
              ({
                Value<int> id = const Value.absent(),
                required int boardSize,
                required String gameMode,
                Value<String?> humanColor = const Value.absent(),
                required double komi,
                Value<int> handicap = const Value.absent(),
                required String scoringRule,
                required String status,
                required String movesSgf,
                Value<String?> result = const Value.absent(),
                required DateTime createdAt,
                required DateTime updatedAt,
              }) => GamesCompanion.insert(
                id: id,
                boardSize: boardSize,
                gameMode: gameMode,
                humanColor: humanColor,
                komi: komi,
                handicap: handicap,
                scoringRule: scoringRule,
                status: status,
                movesSgf: movesSgf,
                result: result,
                createdAt: createdAt,
                updatedAt: updatedAt,
              ),
          withReferenceMapper: (p0) => p0
              .map((e) => (e.readTable(table), BaseReferences(db, table, e)))
              .toList(),
          prefetchHooksCallback: null,
        ),
      );
}

typedef $$GamesTableProcessedTableManager =
    ProcessedTableManager<
      _$AppDatabase,
      $GamesTable,
      GameRow,
      $$GamesTableFilterComposer,
      $$GamesTableOrderingComposer,
      $$GamesTableAnnotationComposer,
      $$GamesTableCreateCompanionBuilder,
      $$GamesTableUpdateCompanionBuilder,
      (GameRow, BaseReferences<_$AppDatabase, $GamesTable, GameRow>),
      GameRow,
      PrefetchHooks Function()
    >;

class $AppDatabaseManager {
  final _$AppDatabase _db;
  $AppDatabaseManager(this._db);
  $$GamesTableTableManager get games =>
      $$GamesTableTableManager(_db, _db.games);
}
