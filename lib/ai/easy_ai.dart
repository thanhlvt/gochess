import 'dart:math' as math;

import 'package:gochess/core/board.dart';
import 'package:gochess/core/game.dart';
import 'package:gochess/core/rules.dart';

import 'ai_player.dart';

/// True if ([col],[row]) looks like a real eye of [color]: every orthogonal
/// neighbor is [color], and at most one diagonal neighbor is not [color]
/// (zero for an edge/corner point, which has fewer diagonals to begin
/// with). This is the standard cheap approximation used by simple bots -
/// it isn't a rigorous life-and-death check, just enough to stop the AI
/// from filling in its own eyes.
bool isLikelyRealEye(Board board, int col, int row, Stone color) {
  if (board.stoneAt(col, row) != Stone.empty) return false;
  final idx = board.indexOf(col, row);
  for (final n in board.neighborsOf(idx)) {
    if (board.stoneAtIndex(n) != color) return false;
  }

  var diagonalCount = 0;
  var enemyDiagonals = 0;
  for (final d in const [(-1, -1), (1, -1), (-1, 1), (1, 1)]) {
    final c = col + d.$1;
    final r = row + d.$2;
    if (!board.isOnBoard(c, r)) continue;
    diagonalCount++;
    if (board.stoneAt(c, r) != color) enemyDiagonals++;
  }
  final allowedEnemyDiagonals = diagonalCount == 4 ? 1 : 0;
  return enemyDiagonals <= allowedEnemyDiagonals;
}

/// Random-legal-move AI with a few heuristics layered on top, per the
/// go-ai-engine skill:
/// 1. Never fills its own real eyes.
/// 2. Prefers, in order: capturing a group currently in atari, rescuing one
///    of its own groups currently in atari (only if the rescue genuinely
///    leaves it with >= 2 liberties), playing near the opponent's last
///    move, then a uniformly random legal move.
/// 3. Avoids moves that put its own group in atari, unless the move
///    captures something.
/// 4. Passes when every remaining legal move is self-harming.
class EasyAi extends AiPlayer {
  final math.Random _random;

  EasyAi({math.Random? random}) : _random = random ?? math.Random();

  @override
  Future<GoMove> genMove(GameState state, Duration timeLimit) async {
    final board = state.board;
    final color = state.toMove;

    final candidates = <int>[];
    for (var i = 0; i < board.pointCount; i++) {
      if (board.stoneAtIndex(i) != Stone.empty) continue;
      final p = board.pointOf(i);
      if (isLikelyRealEye(board, p.col, p.row, color)) continue;
      if (GoRules.isLegal(
        board: board,
        col: p.col,
        row: p.row,
        color: color,
        forbiddenHashes: state.positionHashes,
      )) {
        candidates.add(i);
      }
    }
    if (candidates.isEmpty) return GoMove.pass(color);

    final captureMoves = <int>[];
    final safeMoves = <int>[];
    final nearLastMoveMoves = <int>[];
    final lastMove = state.lastMove;

    for (final idx in candidates) {
      final p = board.pointOf(idx);
      final outcome = GoRules.play(
        board: board,
        col: p.col,
        row: p.row,
        color: color,
        forbiddenHashes: state.positionHashes,
      );
      final placedIdx = outcome.board.indexOf(p.col, p.row);
      final selfAtari = outcome.board.groupAt(placedIdx).liberties.length <= 1;
      final captures = outcome.captured.isNotEmpty;

      if (captures) captureMoves.add(idx);
      if (!captures && selfAtari) continue;
      safeMoves.add(idx);

      if (lastMove != null && lastMove.isPlay) {
        final dist =
            (p.col - lastMove.col!).abs() + (p.row - lastMove.row!).abs();
        if (dist <= 2) nearLastMoveMoves.add(idx);
      }
    }

    final saveMoves = <int>[];
    for (var i = 0; i < board.pointCount; i++) {
      if (board.stoneAtIndex(i) != color) continue;
      final group = board.groupAt(i);
      if (group.liberties.length != 1) continue;
      final libertyIdx = group.liberties.single;
      if (safeMoves.contains(libertyIdx)) saveMoves.add(libertyIdx);
    }

    for (final tier in [
      captureMoves,
      saveMoves,
      nearLastMoveMoves,
      safeMoves,
    ]) {
      if (tier.isEmpty) continue;
      final chosen = tier[_random.nextInt(tier.length)];
      final p = board.pointOf(chosen);
      return GoMove.play(color, p.col, p.row);
    }
    return GoMove.pass(color);
  }
}
