import 'package:drift/drift.dart';
import 'package:gochess/core/board.dart';
import 'package:gochess/core/scoring.dart';
import 'package:gochess/state/game_config.dart';

import 'database.dart';

/// Save/load for games, on top of [AppDatabase]. SGF is the source of
/// truth (see database.dart / local-persistence skill) - this repo only
/// ever stores/retrieves the SGF text plus the metadata needed to
/// reconstruct a [GameConfig] without re-parsing it.
class GameRepository {
  final AppDatabase _db;

  const GameRepository(this._db);

  Future<int> createGame({
    required GameConfig config,
    required double komi,
    required String sgf,
  }) {
    final now = DateTime.now();
    return _db.insertGame(
      GamesCompanion.insert(
        boardSize: config.boardSize,
        gameMode: config.mode.name,
        humanColor: Value(
          config.mode == GameMode.pvp ? null : config.humanColor.name,
        ),
        komi: komi,
        handicap: Value(config.handicap),
        scoringRule: config.scoringRule.name,
        status: 'in_progress',
        movesSgf: sgf,
        createdAt: now,
        updatedAt: now,
      ),
    );
  }

  Future<void> updateProgress({
    required int id,
    required String sgf,
    required bool finished,
    String? result,
  }) {
    return _db.updateGame(
      id,
      GamesCompanion(
        movesSgf: Value(sgf),
        status: Value(finished ? 'finished' : 'in_progress'),
        result: Value(result),
        updatedAt: Value(DateTime.now()),
      ),
    );
  }

  Future<GameRow?> latestInProgress() => _db.latestInProgressGame();

  Future<void> abandon(int id) => _db.markAbandoned(id);

  Future<List<GameRow>> history() => _db.gameHistory();

  Future<void> delete(int id) => _db.deleteGame(id);
}

/// Rebuilds the [GameConfig] a saved [GameRow] was created with, so
/// resuming/replaying wires up the same mode/AI color/etc. SGF itself only
/// encodes the moves and board settings, not "is this vs AI" - see
/// sgf.dart.
GameConfig configFromRow(GameRow row) {
  return GameConfig(
    boardSize: row.boardSize,
    handicap: row.handicap,
    komi: row.komi,
    scoringRule: row.scoringRule == 'japanese'
        ? ScoringRule.japanese
        : ScoringRule.chinese,
    mode: GameMode.values.byName(row.gameMode),
    humanColor: row.humanColor == 'white' ? Stone.white : Stone.black,
    resumeGameId: row.id,
    resumeSgf: row.movesSgf,
  );
}
