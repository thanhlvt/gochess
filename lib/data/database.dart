import 'dart:io';

import 'package:drift/drift.dart';
import 'package:drift/native.dart';
import 'package:path/path.dart' as p;
import 'package:path_provider/path_provider.dart';

part 'database.g.dart';

// If you change a table and need to regenerate database.g.dart:
// `dart run build_runner build` currently fails on this SDK/pubspec combo
// with "'dart compile' does not support build hooks, use 'dart build'
// instead" - sqlite3's newer versions ship a native-assets build hook that
// build_runner's own script-compilation step chokes on. Work around it by
// temporarily adding `dependency_overrides: sqlite3: ^2.4.6` to
// pubspec.yaml (a pre-hooks version) for the `flutter pub get` + codegen
// run only, then removing the override and running `flutter pub get`
// again - the generated code itself doesn't depend on which sqlite3
// version was active while it was generated, only drift's own API, so the
// real (non-overridden) sqlite3 version works fine with it afterwards.

/// One saved game. SGF is the single source of truth for the actual
/// position/history (see local-persistence skill) - loading a game means
/// replaying `movesSgf` through the core rules engine, never deserializing
/// a raw board.
///
/// Named GameRow (not the default "Game") to avoid colliding with
/// core/game.dart's Game, the actual rules-engine game controller.
@DataClassName('GameRow')
class Games extends Table {
  IntColumn get id => integer().autoIncrement()();
  IntColumn get boardSize => integer()();
  TextColumn get gameMode => text()(); // GameMode.name
  TextColumn get humanColor => text().nullable()(); // Stone.name, null=pvp
  RealColumn get komi => real()();
  IntColumn get handicap => integer().withDefault(const Constant(0))();
  TextColumn get scoringRule => text()(); // ScoringRule.name
  TextColumn get status => text()(); // 'in_progress' | 'finished' | 'abandoned'
  TextColumn get movesSgf => text()();
  TextColumn get result => text().nullable()(); // 'B+3.5', 'W+R', ...
  DateTimeColumn get createdAt => dateTime()();
  DateTimeColumn get updatedAt => dateTime()();
}

@DriftDatabase(tables: [Games])
class AppDatabase extends _$AppDatabase {
  AppDatabase() : super(_openConnection());
  AppDatabase.forTesting(super.executor);

  @override
  int get schemaVersion => 1;

  Future<GameRow?> latestInProgressGame() {
    return (select(games)
          ..where((g) => g.status.equals('in_progress'))
          ..orderBy([(g) => OrderingTerm.desc(g.updatedAt)])
          ..limit(1))
        .getSingleOrNull();
  }

  /// Any other in-progress games besides [excludingId] - at most one should
  /// ever exist, but this lets callers clean up defensively.
  Future<List<GameRow>> otherInProgressGames({int? excludingId}) {
    final query = select(games)..where((g) => g.status.equals('in_progress'));
    return query.get().then(
      (rows) => excludingId == null
          ? rows
          : rows.where((r) => r.id != excludingId).toList(),
    );
  }

  Future<List<GameRow>> gameHistory() {
    return (select(games)
          ..where((g) => g.status.equals('finished'))
          ..orderBy([(g) => OrderingTerm.desc(g.updatedAt)]))
        .get();
  }

  Future<int> insertGame(GamesCompanion entry) => into(games).insert(entry);

  Future<void> updateGame(int id, GamesCompanion entry) =>
      (update(games)..where((g) => g.id.equals(id))).write(entry);

  Future<void> markAbandoned(int id) => updateGame(
    id,
    GamesCompanion(
      status: const Value('abandoned'),
      updatedAt: Value(DateTime.now()),
    ),
  );

  Future<void> deleteGame(int id) =>
      (delete(games)..where((g) => g.id.equals(id))).go();
}

LazyDatabase _openConnection() {
  return LazyDatabase(() async {
    final dbFolder = await getApplicationDocumentsDirectory();
    final file = File(p.join(dbFolder.path, 'gochess.sqlite'));
    return NativeDatabase.createInBackground(file);
  });
}
