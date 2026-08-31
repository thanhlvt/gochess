import 'dart:isolate';
import 'dart:math' as math;

import 'package:gochess/core/board.dart';
import 'package:gochess/core/game.dart';
import 'package:gochess/core/rules.dart';
import 'package:gochess/core/scoring.dart';

import 'ai_player.dart';
import 'easy_ai.dart';
import 'fast_board.dart';

const int _pass = -1;

/// Medium difficulty: UCT Monte Carlo Tree Search, entirely in Dart, run
/// inside `Isolate.run` so it never blocks the UI thread. Time-budgeted
/// rather than playout-count-budgeted, per go-ai-engine skill (~2-3s on
/// 9x9, more on larger boards).
class MctsAi extends AiPlayer {
  final double komi;
  final Duration Function(int boardSize)? timeLimitOverride;

  MctsAi({required this.komi, this.timeLimitOverride});

  @override
  Future<GoMove> genMove(GameState state, Duration timeLimit) async {
    final board = state.board;
    final stonesCopy = FastBoard.fromBoard(board).stones;
    final size = board.size;
    final rootColor = state.toMove == Stone.black
        ? FastBoard.black
        : FastBoard.white;
    final komiLocal = komi;
    final budget =
        timeLimitOverride?.call(size).inMilliseconds ??
        timeLimit.inMilliseconds;

    // If the real game's last move was a single-stone capture, this is a
    // live simple-ko point right now: immediately retaking it would repeat
    // the position from before that capture. The search otherwise has no
    // way to know this (each call starts fresh with no ko memory), so seed
    // it explicitly rather than relying solely on the post-search legality
    // check below.
    final rootKoPoint = state.lastCaptured.length == 1
        ? state.lastCaptured.first
        : null;

    final moveIndex = await Isolate.run<int>(() {
      final fastBoard = FastBoard.fromRaw(size, stonesCopy);
      return _search(fastBoard, rootColor, komiLocal, budget, rootKoPoint);
    });

    if (moveIndex == _pass) return GoMove.pass(state.toMove);
    final col = moveIndex % size;
    final row = moveIndex ~/ size;

    // The search only tracks *simple* ko internally (see fast_board.dart),
    // not full positional superko, so on rare occasions it can settle on a
    // move that the real game's history actually forbids. Validate against
    // the real rules before committing to it, falling back to Easy's
    // heuristic (which always checks the real `positionHashes`) so we
    // never hand back an illegal move.
    if (!GoRules.isLegal(
      board: state.board,
      col: col,
      row: row,
      color: state.toMove,
      forbiddenHashes: state.positionHashes,
    )) {
      return EasyAi().genMove(state, timeLimit);
    }
    return GoMove.play(state.toMove, col, row);
  }
}

class _Node {
  final int move; // board index, or `_pass`
  final int mover; // FastBoard.black / FastBoard.white
  final bool bothPassed;
  final _Node? parent;
  final List<_Node> children = [];
  late List<int> untriedMoves;
  int visits = 0;
  double wins = 0;

  _Node({
    required this.move,
    required this.mover,
    required this.bothPassed,
    this.parent,
  });
}

int _search(
  FastBoard rootBoard,
  int rootColor,
  double komi,
  int budgetMs,
  int? rootKoPoint,
) {
  final random = math.Random();
  final deadline = DateTime.now().add(Duration(milliseconds: budgetMs));
  final root = _Node(
    move: _pass,
    mover: FastBoard.opponentOf(rootColor),
    bothPassed: false,
  );
  root.untriedMoves = _candidateMoves(
    rootBoard,
    rootColor,
    random,
    koPoint: rootKoPoint,
  );

  var iterations = 0;
  while (iterations == 0 || DateTime.now().isBefore(deadline)) {
    _simulate(rootBoard, rootColor, root, komi, random, rootKoPoint);
    iterations++;
  }

  if (root.children.isEmpty) return _pass;
  var best = root.children.first;
  for (final c in root.children) {
    if (c.visits > best.visits) best = c;
  }
  return best.move;
}

void _simulate(
  FastBoard rootBoard,
  int rootColor,
  _Node root,
  double komi,
  math.Random random,
  int? rootKoPoint,
) {
  final board = rootBoard.clone();
  var color = rootColor;
  int? koPoint = rootKoPoint;
  var node = root;
  final path = <_Node>[root];

  while (node.untriedMoves.isEmpty && node.children.isNotEmpty) {
    node = _selectUct(node, random);
    koPoint = _applyMove(board, node.move, node.mover, koPoint);
    color = FastBoard.opponentOf(node.mover);
    path.add(node);
  }

  Stone? winner;
  if (node.bothPassed) {
    winner = Scoring.score(
      board: board.toCoreBoard(),
      deadStones: const {},
      rule: ScoringRule.chinese,
      komi: komi,
      prisoners: const {Stone.black: 0, Stone.white: 0},
    ).winner;
  } else {
    _Node child;
    while (true) {
      if (node.untriedMoves.isEmpty) {
        // Every remaining untried candidate turned out illegal (suicide);
        // pass is always legal, so fall back to it.
        child = _Node(
          move: _pass,
          mover: color,
          bothPassed: node.move == _pass,
          parent: node,
        );
        koPoint = null;
        break;
      }
      final pick = random.nextInt(node.untriedMoves.length);
      final moveIdx = node.untriedMoves.removeAt(pick);
      final newKoPoint = _applyMove(board, moveIdx, color, koPoint);
      if (moveIdx != _pass && !_lastApplySucceeded) {
        continue; // suicide: try another untried move
      }
      child = _Node(
        move: moveIdx,
        mover: color,
        bothPassed: moveIdx == _pass && node.move == _pass,
        parent: node,
      );
      koPoint = newKoPoint;
      break;
    }
    node.children.add(child);
    path.add(child);
    color = FastBoard.opponentOf(color);
    node = child;

    if (node.bothPassed) {
      // A terminal leaf: give it an empty move list so it's never expanded
      // further, and so a later simulation's selection loop can safely
      // read `untriedMoves` again if UCT re-visits this exact leaf.
      node.untriedMoves = const [];
      winner = Scoring.score(
        board: board.toCoreBoard(),
        deadStones: const {},
        rule: ScoringRule.chinese,
        komi: komi,
        prisoners: const {Stone.black: 0, Stone.white: 0},
      ).winner;
    } else {
      node.untriedMoves = _candidateMoves(
        board,
        color,
        random,
        koPoint: koPoint,
      );
      winner = _rollout(board, color, koPoint, komi, random);
    }
  }

  final blackWins = winner == null ? 0.5 : (winner == Stone.black ? 1.0 : 0.0);
  for (final n in path) {
    n.visits++;
    n.wins += n.mover == FastBoard.black ? blackWins : (1.0 - blackWins);
  }
}

bool _lastApplySucceeded = true;

/// Applies [move] (a board index or [_pass]) by [color] to [board]. Returns
/// the new simple-ko point (or null), tracked via the module-level
/// [_lastApplySucceeded] flag since a suicide attempt must be reported back
/// to the caller without throwing (hot path).
int? _applyMove(FastBoard board, int move, int color, int? koPoint) {
  if (move == _pass) {
    _lastApplySucceeded = true;
    return null;
  }
  final col = move % board.size;
  final row = move ~/ board.size;
  final captured = board.play(col, row, color, koPoint: koPoint);
  if (captured == null) {
    _lastApplySucceeded = false;
    return koPoint;
  }
  _lastApplySucceeded = true;
  return captured.length == 1 ? captured.first : null;
}

_Node _selectUct(_Node node, math.Random random) {
  const c = 1.4;
  final logParent = math.log(node.visits < 1 ? 1 : node.visits);
  _Node? best;
  var bestScore = double.negativeInfinity;
  for (final child in node.children) {
    final winRate = child.wins / child.visits;
    final score = winRate + c * math.sqrt(logParent / child.visits);
    if (score > bestScore) {
      bestScore = score;
      best = child;
    }
  }
  return best!;
}

const _tacticalRadius = 2;
const _maxTreeCandidates = 24;

/// Candidate moves for tree expansion.
///
/// Two things keep the branching factor low enough that UCT can actually
/// gather enough visits per candidate to tell good moves from bad ones
/// within the time budget (offering all ~n empty points uniformly leaves so
/// few visits each that the exploration term dominates for the *entire*
/// budget, never converging on the better moves):
/// - Prefer points within [_tacticalRadius] of an existing stone (early
///   tree search should focus on locally relevant fights, not tenuki to a
///   random empty corner) - falling back to the full board only when too
///   few such points exist (e.g. the very first moves of the game).
/// - Cap the result at [_maxTreeCandidates] regardless.
///
/// Pass is only included when there is no real candidate left - under
/// Chinese area scoring (used throughout search/rollout regardless of the
/// real game's scoring rule), filling your own remaining dame or territory
/// never costs points, so deferring pass until forced loses nothing and
/// stops the tree from ever giving up on territory early.
List<int> _candidateMoves(
  FastBoard board,
  int color,
  math.Random random, {
  int? koPoint,
}) {
  final all = <int>[];
  for (var i = 0; i < board.stones.length; i++) {
    if (board.stones[i] != FastBoard.empty) continue;
    if (i == koPoint) continue;
    final col = i % board.size;
    final row = i ~/ board.size;
    if (isLikelyRealEyeFast(board, col, row, color)) continue;
    all.add(i);
  }
  if (all.isEmpty) return [_pass];

  final near = <int>[];
  for (final idx in all) {
    final col = idx % board.size;
    final row = idx ~/ board.size;
    if (_hasStoneWithin(board, col, row, _tacticalRadius)) near.add(idx);
  }

  final pool = near.length >= 8 ? near : all;
  pool.shuffle(random);
  return pool.length > _maxTreeCandidates
      ? pool.sublist(0, _maxTreeCandidates)
      : pool;
}

bool _hasStoneWithin(FastBoard board, int col, int row, int radius) {
  for (var dc = -radius; dc <= radius; dc++) {
    for (var dr = -radius; dr <= radius; dr++) {
      if (dc == 0 && dr == 0) continue;
      final c = col + dc;
      final r = row + dr;
      if (!board.isOnBoard(c, r)) continue;
      if (board.stones[board.indexOf(c, r)] != FastBoard.empty) return true;
    }
  }
  return false;
}

/// Random (eye-avoiding, self-atari-avoiding where possible) playout from
/// [board]/[color] to the end of the game, capped at `size^2 * 3` moves as
/// a safety valve. Scores the final position with Chinese rules
/// regardless of the real game's scoring rule (Chinese area-counting is
/// trivial to compute automatically; Japanese would need life/death and
/// prisoner bookkeeping playouts don't track).
Stone? _rollout(
  FastBoard board,
  int color,
  int? koPoint,
  double komi,
  math.Random random,
) {
  final maxMoves = board.size * board.size * 3;
  var consecutivePasses = 0;
  var movesPlayed = 0;

  while (consecutivePasses < 2 && movesPlayed < maxMoves) {
    // _selectPlayoutMove already applies the move it picks (or leaves the
    // board untouched for a pass) - it must NOT be re-applied here.
    final (move, captured) = _selectPlayoutMove(board, color, koPoint, random);
    if (move == _pass) {
      consecutivePasses++;
      koPoint = null;
    } else {
      consecutivePasses = 0;
      koPoint = captured!.length == 1 ? captured.first : null;
    }
    color = FastBoard.opponentOf(color);
    movesPlayed++;
  }

  return Scoring.score(
    board: board.toCoreBoard(),
    deadStones: const {},
    rule: ScoringRule.chinese,
    komi: komi,
    prisoners: const {Stone.black: 0, Stone.white: 0},
  ).winner;
}

/// Scans empty points in random order and returns the first legal,
/// non-eye-filling move that either captures something or doesn't leave
/// its own group in atari (falling back to any legal non-eye move, then to
/// pass). This mirrors Easy AI's "don't fill eyes / don't self-atari"
/// spirit at playout speed (see easy_ai.dart).
///
/// The chosen move (if any) is already applied to [board] by the time this
/// returns - callers must not play it again.
(int, Set<int>?) _selectPlayoutMove(
  FastBoard board,
  int color,
  int? koPoint,
  math.Random random,
) {
  final n = board.stones.length;
  final start = random.nextInt(n);
  int? fallback;

  for (var offset = 0; offset < n; offset++) {
    final idx = (start + offset) % n;
    if (board.stones[idx] != FastBoard.empty) continue;
    if (koPoint != null && idx == koPoint) continue;
    final col = idx % board.size;
    final row = idx ~/ board.size;
    if (isLikelyRealEyeFast(board, col, row, color)) continue;

    final captured = board.play(col, row, color, koPoint: koPoint);
    if (captured == null) continue; // suicide

    final selfAtari = board.lastMoveLiberties <= 1;
    if (captured.isEmpty && selfAtari) {
      fallback ??= idx;
      board.undoNonCapturingMove(col, row);
      continue;
    }
    return (idx, captured);
  }

  if (fallback != null) {
    final col = fallback % board.size;
    final row = fallback ~/ board.size;
    final captured = board.play(col, row, color, koPoint: koPoint)!;
    return (fallback, captured);
  }
  return (_pass, null);
}
