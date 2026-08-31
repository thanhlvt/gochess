import 'package:gochess/core/board.dart';
import 'package:gochess/core/scoring.dart';

enum GameMode { pvp, aiEasy, aiMedium, aiHard }

/// Everything needed to start a new game. Kept separate from [Game] itself
/// so the home/setup screen can build one without touching the engine.
class GameConfig {
  final int boardSize;
  final int handicap;
  final double? komi;
  final ScoringRule scoringRule;
  final GameMode mode;

  /// Which color the human plays when [mode] is an AI mode. Ignored for pvp.
  final Stone humanColor;

  /// PvP only: flips the panel for the black player 180 deg so two people
  /// can sit across a table from each other.
  final bool tableMode;

  /// Set together to resume a saved game: [resumeGameId] is the database
  /// row to keep updating, [resumeSgf] is replayed through the rules
  /// engine instead of starting a fresh board (see sgf.dart / GameRepository).
  final int? resumeGameId;
  final String? resumeSgf;

  const GameConfig({
    required this.boardSize,
    this.handicap = 0,
    this.komi,
    this.scoringRule = ScoringRule.chinese,
    this.mode = GameMode.pvp,
    this.humanColor = Stone.black,
    this.tableMode = false,
    this.resumeGameId,
    this.resumeSgf,
  });
}
