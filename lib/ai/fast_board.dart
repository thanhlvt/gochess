import 'dart:typed_data';

import 'package:gochess/core/board.dart';

/// Mutable board used only inside AI search (MCTS tree + playouts).
///
/// `core/board.dart`'s `Board` is immutable and copies its whole stone list
/// on every placement - correct and simple, but per the go-ai-engine skill
/// "using the immutable core board in playouts is unacceptably slow".
/// `FastBoard` mutates a flat `Uint8List` in place instead.
///
/// Trade-off: for speed, `play` only enforces simple ko (the caller passes
/// the single most-recently-vacated point from a one-stone capture, if
/// any) rather than full positional superko. That's a deliberate
/// approximation for the search's internal lookahead only - the real game
/// (`core/rules.dart`) always enforces full positional superko on the move
/// actually applied to the board.
class FastBoard {
  static const int empty = 0;
  static const int black = 1;
  static const int white = 2;

  final int size;
  final Uint8List stones;

  FastBoard(this.size) : stones = Uint8List(size * size);

  FastBoard._(this.size, this.stones);

  /// Builds directly from a raw stone array (0/1/2 per [empty]/[black]/
  /// [white]), e.g. one sent across an isolate boundary.
  factory FastBoard.fromRaw(int size, Uint8List stones) =>
      FastBoard._(size, stones);

  factory FastBoard.fromBoard(Board board) {
    final stones = Uint8List(board.pointCount);
    for (var i = 0; i < board.pointCount; i++) {
      stones[i] = switch (board.stoneAtIndex(i)) {
        Stone.empty => empty,
        Stone.black => black,
        Stone.white => white,
      };
    }
    return FastBoard._(board.size, stones);
  }

  FastBoard clone() => FastBoard._(size, Uint8List.fromList(stones));

  static int opponentOf(int color) => color == black ? white : black;

  int indexOf(int col, int row) => row * size + col;

  bool isOnBoard(int col, int row) =>
      col >= 0 && col < size && row >= 0 && row < size;

  int countStones(int color) {
    var count = 0;
    for (final s in stones) {
      if (s == color) count++;
    }
    return count;
  }

  List<int> neighborsOf(int index) => _neighborCache(size)[index];

  /// Flood-fills the connected group at [index] (must be non-empty) and its
  /// liberties.
  ({Set<int> stones, Set<int> liberties}) groupAt(int index) {
    final color = stones[index];
    final groupStones = <int>{index};
    final liberties = <int>{};
    final stack = <int>[index];
    while (stack.isNotEmpty) {
      final current = stack.removeLast();
      for (final n in neighborsOf(current)) {
        final s = stones[n];
        if (s == empty) {
          liberties.add(n);
        } else if (s == color && groupStones.add(n)) {
          stack.add(n);
        }
      }
    }
    return (stones: groupStones, liberties: liberties);
  }

  /// Liberty count of the group placed by the most recent successful
  /// [play] call. A side channel so hot callers (the playout policy) don't
  /// need to redo the same flood-fill [play] already did internally just
  /// to check whether the move was self-atari.
  int lastMoveLiberties = 0;

  /// Attempts to play [color] (must be [black] or [white]) at ([col],
  /// [row]). [koPoint], if given, is a single point that may not be played
  /// on (a simple-ko ban carried over from the previous move).
  ///
  /// Returns the set of captured indices on success (mutating the board),
  /// or `null` if the move is illegal (occupied, the ko point, or
  /// suicide - in which case the board is left unchanged).
  Set<int>? play(int col, int row, int color, {int? koPoint}) {
    final idx = indexOf(col, row);
    if (stones[idx] != empty) return null;
    if (koPoint != null && idx == koPoint) return null;

    stones[idx] = color;
    final opponent = opponentOf(color);
    final captured = <int>{};
    for (final n in neighborsOf(idx)) {
      // Skip neighbors already known to be part of a captured group -
      // otherwise a 2-stone enemy group touching us on two sides gets
      // flood-filled twice.
      if (stones[n] != opponent || captured.contains(n)) continue;
      final group = groupAt(n);
      if (group.liberties.isEmpty) captured.addAll(group.stones);
    }
    for (final c in captured) {
      stones[c] = empty;
    }

    final ownLiberties = groupAt(idx).liberties;
    if (ownLiberties.isEmpty) {
      // Suicide: revert. Captures only happened above (opponent stones);
      // restore them before clearing our own attempted placement.
      for (final c in captured) {
        stones[c] = opponent;
      }
      stones[idx] = empty;
      return null;
    }
    lastMoveLiberties = ownLiberties.length;
    return captured;
  }

  /// Undoes a move that is known to have captured nothing (used by the
  /// playout policy to cheaply back out of a self-atari attempt).
  void undoNonCapturingMove(int col, int row) {
    stones[indexOf(col, row)] = empty;
  }

  /// Converts to an immutable core [Board], for scoring a finished playout
  /// with the real `Scoring` implementation instead of duplicating it.
  Board toCoreBoard() {
    var board = Board.empty(size);
    for (var i = 0; i < stones.length; i++) {
      if (stones[i] == empty) continue;
      final p = board.pointOf(i);
      board = board.place(
        p.col,
        p.row,
        stones[i] == black ? Stone.black : Stone.white,
      );
    }
    return board;
  }
}

final Map<int, List<List<int>>> _neighborCacheTable = {};

List<List<int>> _neighborCache(int size) {
  return _neighborCacheTable.putIfAbsent(size, () {
    final n = size * size;
    return List.generate(n, (idx) {
      final col = idx % size;
      final row = idx ~/ size;
      final result = <int>[];
      if (col > 0) result.add(idx - 1);
      if (col < size - 1) result.add(idx + 1);
      if (row > 0) result.add(idx - size);
      if (row < size - 1) result.add(idx + size);
      return result;
    });
  });
}

/// Same real-eye approximation as `easy_ai.dart`'s `isLikelyRealEye`, for
/// [FastBoard] instead of the immutable core `Board`.
bool isLikelyRealEyeFast(FastBoard board, int col, int row, int color) {
  final idx = board.indexOf(col, row);
  if (board.stones[idx] != FastBoard.empty) return false;
  for (final n in board.neighborsOf(idx)) {
    if (board.stones[n] != color) return false;
  }

  var diagonalCount = 0;
  var enemyDiagonals = 0;
  for (final d in const [(-1, -1), (1, -1), (-1, 1), (1, 1)]) {
    final c = col + d.$1;
    final r = row + d.$2;
    if (!board.isOnBoard(c, r)) continue;
    diagonalCount++;
    if (board.stones[board.indexOf(c, r)] != color) enemyDiagonals++;
  }
  final allowedEnemyDiagonals = diagonalCount == 4 ? 1 : 0;
  return enemyDiagonals <= allowedEnemyDiagonals;
}
