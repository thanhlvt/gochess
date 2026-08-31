import 'dart:async';
import 'dart:ffi';
import 'dart:io';
import 'dart:isolate';

import 'package:ffi/ffi.dart';
import 'package:gochess/core/board.dart';
import 'package:gochess/core/game.dart';

import 'ai_player.dart';
import 'gnugo_bindings.dart';
import 'mcts_ai.dart';

/// Returns the strongest AI available for "Hard" difficulty: real GNU Go
/// over dart:ffi where the native library is built (Android only for now,
/// see native/gnugo/), or a heuristic-strengthened MCTS everywhere else -
/// per PLAN.md's documented fallback strategy. Either way the caller only
/// ever sees the [AiPlayer] interface.
AiPlayer createHardAi({required int boardSize, required double komi}) {
  if (Platform.isAndroid) {
    return GnuGoAi(komi: komi, hardFallbackBoardSize: boardSize);
  }
  return _hardFallback(komi);
}

AiPlayer _hardFallback(double komi) => MctsAi(
      komi: komi,
      timeLimitOverride: (boardSize) {
        final base = switch (boardSize) {
          19 => const Duration(seconds: 4),
          13 => const Duration(seconds: 3),
          _ => const Duration(seconds: 2),
        };
        return base * 3;
      },
    );

/// GNU Go (GPL-licensed, see native/gnugo-3.8/COPYING) via dart:ffi.
///
/// GNU Go keeps all engine state in process globals, so every call must go
/// through one dedicated, long-lived isolate, strictly sequentially (per
/// go-ai-engine skill). This class starts that isolate lazily on first use
/// and talks to it over a single SendPort; since messages sent through one
/// SendPort are always delivered and processed in order, the calls made
/// here don't need their own separate queue.
///
/// Because the native engine keeps its *own* board incrementally (unlike
/// EasyAi/MctsAi, which recompute fresh from `GameState` every call), this
/// must be a single long-lived instance for one game, exactly like
/// GameController already does for every AiPlayer: on the first call it
/// replays any pre-placed (handicap) stones, and on every later call it
/// first tells the engine about the opponent's most recent move before
/// asking it to generate its own.
class GnuGoAi extends AiPlayer {
  final double komi;
  final int level;
  final int hardFallbackBoardSize;

  Isolate? _isolate;
  SendPort? _commandPort;
  bool _gameStarted = false;
  AiPlayer? _fallback;

  GnuGoAi({
    required this.komi,
    required this.hardFallbackBoardSize,
    this.level = 10,
  });

  Future<void> _ensureStarted() async {
    if (_commandPort != null) return;
    final receivePort = ReceivePort();
    final errorPort = ReceivePort();
    _isolate = await Isolate.spawn(
      _gnuGoIsolateMain,
      receivePort.sendPort,
      onError: errorPort.sendPort,
      errorsAreFatal: true,
    );

    final completer = Completer<SendPort>();
    final portSub = receivePort.listen((message) {
      if (!completer.isCompleted && message is SendPort) {
        completer.complete(message);
      }
    });
    final errorSub = errorPort.listen((error) {
      if (!completer.isCompleted) {
        completer.completeError(
          StateError('gnugo isolate failed to start: $error'),
        );
      }
    });

    try {
      _commandPort = await completer.future;
    } finally {
      await portSub.cancel();
      await errorSub.cancel();
      errorPort.close();
    }
  }

  @override
  Future<GoMove> genMove(GameState state, Duration timeLimit) async {
    // If the native engine ever misbehaves, fall back permanently for the
    // rest of this game rather than leaving the player stuck.
    final fallback = _fallback;
    if (fallback != null) return fallback.genMove(state, timeLimit);

    try {
      return await _genMoveViaGnuGo(state);
    } catch (_) {
      _fallback = _hardFallback(komi);
      dispose();
      return _fallback!.genMove(state, timeLimit);
    }
  }

  Future<GoMove> _genMoveViaGnuGo(GameState state) async {
    await _ensureStarted();
    final myColor =
        state.toMove == Stone.black ? GnuGoBindings.black : GnuGoBindings.white;

    if (!_gameStarted) {
      _commandPort!.send(
        _NewGameCmd(boardsize: state.board.size, komi: komi, level: level),
      );
      for (var i = 0; i < state.board.pointCount; i++) {
        final s = state.board.stoneAtIndex(i);
        if (s == Stone.empty) continue;
        final p = state.board.pointOf(i);
        final color = s == Stone.black ? GnuGoBindings.black : GnuGoBindings.white;
        _commandPort!.send(_AddStoneCmd(color: color, x: p.col, y: p.row));
      }
      _gameStarted = true;
    } else {
      final lastMove = state.lastMove;
      if (lastMove != null && !lastMove.isResign) {
        final oppColor = lastMove.color == Stone.black
            ? GnuGoBindings.black
            : GnuGoBindings.white;
        final x = lastMove.isPass ? -1 : lastMove.col!;
        final y = lastMove.isPass ? -1 : lastMove.row!;
        _commandPort!.send(_PlayMoveCmd(color: oppColor, x: x, y: y));
      }
    }

    final replyPort = ReceivePort();
    _commandPort!.send(_GenMoveCmd(color: myColor, replyPort: replyPort.sendPort));
    final result = await replyPort.first as _MoveResult;
    replyPort.close();

    if (result.resign || result.x < 0 || result.y < 0) {
      return GoMove.pass(state.toMove);
    }
    return GoMove.play(state.toMove, result.x, result.y);
  }

  @override
  void dispose() {
    _isolate?.kill(priority: Isolate.immediate);
    _isolate = null;
    _commandPort = null;
    _gameStarted = false;
  }
}

// ---------------------------------------------------------------------
// Isolate-side protocol. Every class here must hold only primitive fields
// so instances can be sent across the isolate boundary.
// ---------------------------------------------------------------------

class _NewGameCmd {
  final int boardsize;
  final double komi;
  final int level;
  const _NewGameCmd({required this.boardsize, required this.komi, required this.level});
}

class _PlayMoveCmd {
  final int color;
  final int x;
  final int y;
  const _PlayMoveCmd({required this.color, required this.x, required this.y});
}

class _AddStoneCmd {
  final int color;
  final int x;
  final int y;
  const _AddStoneCmd({required this.color, required this.x, required this.y});
}

class _GenMoveCmd {
  final int color;
  final SendPort replyPort;
  const _GenMoveCmd({required this.color, required this.replyPort});
}

class _MoveResult {
  final int x;
  final int y;
  final bool resign;
  const _MoveResult(this.x, this.y, this.resign);
}

void _gnuGoIsolateMain(SendPort mainSendPort) {
  final commandPort = ReceivePort();
  mainSendPort.send(commandPort.sendPort);

  final bindings = GnuGoBindings.tryLoad();
  if (bindings == null) {
    throw StateError('libgnugo.so is not available on this platform');
  }
  bindings.init();

  commandPort.listen((message) {
    switch (message) {
      case _NewGameCmd():
        bindings.newGame(message.boardsize, message.komi, message.level);
      case _AddStoneCmd():
        bindings.addStone(message.color, message.x, message.y);
      case _PlayMoveCmd():
        bindings.playMove(message.color, message.x, message.y);
      case _GenMoveCmd():
        final outX = calloc<Int32>();
        final outY = calloc<Int32>();
        try {
          final resign =
              bindings.generateMove(message.color, outX, outY) != 0;
          message.replyPort
              .send(_MoveResult(outX.value, outY.value, resign));
        } finally {
          calloc.free(outX);
          calloc.free(outY);
        }
    }
  });
}
