import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:gochess/ai/ai_player.dart';
import 'package:gochess/ai/easy_ai.dart';
import 'package:gochess/ai/gnugo_ffi.dart';
import 'package:gochess/ai/mcts_ai.dart';
import 'package:gochess/core/board.dart';
import 'package:gochess/core/game.dart';
import 'package:gochess/core/rules.dart';
import 'package:gochess/core/scoring.dart';
import 'package:gochess/core/sgf.dart';
import 'package:gochess/data/game_repo.dart';

import 'data_providers.dart';
import 'game_config.dart';

/// Immutable snapshot the UI rebuilds from. Wraps [Game]'s mutable pointer
/// so Riverpod sees a fresh value (and notifies listeners) after every
/// action, per `UI tap -> GameController.playMove() -> ... -> new state`.
class GameViewState {
  final GameState state;
  final int boardSize;
  final double komi;
  final int handicap;
  final ScoringRule scoringRule;
  final bool canUndo;
  final bool canRedo;
  final bool isAiThinking;

  /// True from the moment any action (move/pass/undo/redo/resign) is
  /// initiated until its whole async chain (persist + possible AI reply)
  /// has settled. Always true while [isAiThinking] is. The UI should gate
  /// all controls on this - not on [isAiThinking] alone - so a second tap
  /// can't slip in during the persist-before-AI-trigger window and start a
  /// second, overlapping action (see [GameController]).
  final bool isBusy;

  const GameViewState({
    required this.state,
    required this.boardSize,
    required this.komi,
    required this.handicap,
    required this.scoringRule,
    required this.canUndo,
    required this.canRedo,
    required this.isAiThinking,
    required this.isBusy,
  });
}

Duration _aiTimeLimit(GameMode mode, int boardSize) {
  final base = switch (boardSize) {
    19 => const Duration(seconds: 4),
    13 => const Duration(seconds: 3),
    _ => const Duration(seconds: 2),
  };
  // GnuGoAi (real Hard AI) ignores this and searches to its own level-based
  // depth instead; this only matters for the MCTS fallback used when the
  // native engine isn't available on the current platform.
  return mode == GameMode.aiHard ? base * 3 : base;
}

class GameController extends StateNotifier<GameViewState> {
  final Game _game;
  final GameConfig _config;
  final GameRepository _repo;
  final AiPlayer? _aiPlayer;
  final Stone? _aiColor;
  final GameMode _mode;
  int? _gameId;
  bool _aiThinking = false;
  bool _busy = false;
  bool _disposed = false;

  factory GameController(GameConfig config, GameRepository repo) {
    final game = config.resumeSgf != null
        ? gameFromSgf(config.resumeSgf!)
        : Game(
            boardSize: config.boardSize,
            handicap: config.handicap,
            komi: config.komi,
            scoringRule: config.scoringRule,
          );

    AiPlayer? ai;
    Stone? aiColor;
    switch (config.mode) {
      case GameMode.pvp:
        break;
      case GameMode.aiEasy:
        ai = EasyAi();
        aiColor = config.humanColor.opponent;
      case GameMode.aiMedium:
        ai = MctsAi(komi: game.komi);
        aiColor = config.humanColor.opponent;
      case GameMode.aiHard:
        ai = createHardAi(boardSize: game.boardSize, komi: game.komi);
        aiColor = config.humanColor.opponent;
    }

    final controller = GameController._(
      game,
      config,
      repo,
      ai,
      aiColor,
      config.mode,
    );
    controller._gameId = config.resumeGameId;
    controller._maybeTriggerAi();
    return controller;
  }

  GameController._(
    this._game,
    this._config,
    this._repo,
    this._aiPlayer,
    this._aiColor,
    this._mode,
  ) : super(_snapshot(_game, false, false));

  static GameViewState _snapshot(Game game, bool aiThinking, bool busy) =>
      GameViewState(
        state: game.current,
        boardSize: game.boardSize,
        komi: game.komi,
        handicap: game.handicap,
        scoringRule: game.scoringRule,
        canUndo: game.canUndo,
        canRedo: game.canRedo,
        isAiThinking: aiThinking,
        isBusy: busy || aiThinking,
      );

  void _sync() {
    if (!_disposed) state = _snapshot(_game, _aiThinking, _busy);
  }

  /// Auto-save, per local-persistence skill: after every move/pass/resign,
  /// and always awaited before letting the AI think so killing the app
  /// mid-think can never lose the human's move.
  Future<void> _persist() async {
    final sgf = gameToSgf(_game);
    final finished = _game.current.phase == GamePhase.finished;
    final result = finished ? computeAutoResult(_game) : null;
    final id = _gameId;
    if (id == null) {
      _gameId = await _repo.createGame(
        config: _config,
        komi: _game.komi,
        sgf: sgf,
      );
      if (finished) {
        await _repo.updateProgress(
          id: _gameId!,
          sgf: sgf,
          finished: true,
          result: result,
        );
      }
    } else {
      await _repo.updateProgress(
        id: id,
        sgf: sgf,
        finished: finished,
        result: result,
      );
    }
  }

  Future<void> _persistThenMaybeTriggerAi() async {
    await _persist();
    if (!_disposed) await _maybeTriggerAi();
    _busy = false;
    _sync();
  }

  Future<void> _maybeTriggerAi() async {
    final ai = _aiPlayer;
    if (ai == null) return;
    if (_game.current.phase != GamePhase.playing) return;
    if (_game.current.toMove != _aiColor) return;

    _aiThinking = true;
    _sync();
    final timeLimit = _aiTimeLimit(_mode, _game.boardSize);
    final move = await ai.genMove(_game.current, timeLimit);
    if (_disposed) return;
    _aiThinking = false;

    // The position may have changed underneath us (e.g. undo) while the AI
    // was thinking; only apply the move if it's still legal to do so.
    if (_game.current.phase == GamePhase.playing &&
        _game.current.toMove == _aiColor) {
      if (move.isPass) {
        _game.pass();
      } else {
        try {
          _game.playMove(move.col!, move.row!);
        } on IllegalMoveException {
          // Stale move for a position that changed underneath us; skip.
        }
      }
      _sync();
      await _persist();
    } else {
      _sync();
    }
  }

  /// Returns true if the move was legal (and was played).
  bool playMove(int col, int row) {
    if (_busy) return false;
    try {
      _game.playMove(col, row);
    } on IllegalMoveException {
      return false;
    }
    _busy = true;
    _sync();
    _persistThenMaybeTriggerAi();
    return true;
  }

  void pass() {
    if (_busy) return;
    _game.pass();
    _busy = true;
    _sync();
    _persistThenMaybeTriggerAi();
  }

  void resign() {
    if (_busy) return;
    _game.resign();
    _busy = true;
    _sync();
    _persistThenMaybeTriggerAi();
  }

  /// In an AI mode, undoing lands one ply back on the AI's own turn -
  /// which would just make it move again right away, so the human's move
  /// never actually goes away. Step back a second ply in that case so
  /// undo always returns control to the human with their move undone.
  void undo() {
    if (_busy) return;
    _game.undo();
    if (_aiPlayer != null && _game.current.toMove == _aiColor && _game.canUndo) {
      _game.undo();
    }
    _busy = true;
    _sync();
    _persistThenMaybeTriggerAi();
  }

  /// Mirrors [undo]: redoing one ply in an AI mode would land on the AI's
  /// turn and trigger a freshly-generated (possibly different) reply
  /// instead of restoring the original one from history, so step forward a
  /// second ply to replay the whole round at once.
  void redo() {
    if (_busy) return;
    _game.redo();
    if (_aiPlayer != null && _game.current.toMove == _aiColor && _game.canRedo) {
      _game.redo();
    }
    _busy = true;
    _sync();
    _persistThenMaybeTriggerAi();
  }

  void toggleDeadGroup(int col, int row) {
    _game.toggleDeadGroup(col, row);
    _sync();
  }

  void resumePlaying() {
    _game.resumePlaying();
    _sync();
  }

  void finishScoring() {
    _game.finishScoring();
    _sync();
    _persist();
  }

  ScoreResult computeScore() => _game.computeScore();

  @override
  void dispose() {
    _disposed = true;
    _aiPlayer?.dispose();
    super.dispose();
  }
}

final gameControllerProvider = StateNotifierProvider.autoDispose
    .family<GameController, GameViewState, GameConfig>(
      (ref, config) =>
          GameController(config, ref.watch(gameRepositoryProvider)),
    );
