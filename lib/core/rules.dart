import 'board.dart';

/// Thrown when a move violates the rules of Go. [reason] is a short,
/// machine-stable identifier (not localized UI text).
class IllegalMoveException implements Exception {
  final String reason;

  const IllegalMoveException(this.reason);

  @override
  String toString() => 'IllegalMoveException: $reason';
}

/// Result of successfully applying a move: the resulting board and the set
/// of opponent stone indices that were captured.
class MoveOutcome {
  final Board board;
  final Set<int> captured;

  const MoveOutcome(this.board, this.captured);
}

/// Stateless Go rules: legality of placing a stone (capture, suicide,
/// positional superko). Turn order, pass/resign, and history bookkeeping are
/// the responsibility of `GameState`/`Game` in game.dart.
class GoRules {
  const GoRules._();

  /// Attempts to play [color] at ([col], [row]) on [board].
  ///
  /// Order of operations matters and must not change:
  /// 1. The point must be on the board and empty.
  /// 2. The stone is placed.
  /// 3. Any adjacent opponent group left with zero liberties is captured.
  /// 4. Only then is the placed stone's own group checked for suicide.
  ///    (This lets a move that captures to survive succeed.)
  /// 5. The resulting position's hash must not appear in [forbiddenHashes]
  ///    (positional superko; also covers simple ko).
  ///
  /// Throws [IllegalMoveException] if the move is not legal.
  static MoveOutcome play({
    required Board board,
    required int col,
    required int row,
    required Stone color,
    required Set<int> forbiddenHashes,
  }) {
    if (!board.isOnBoard(col, row)) {
      throw const IllegalMoveException('out of board');
    }
    if (board.stoneAt(col, row) != Stone.empty) {
      throw const IllegalMoveException('point occupied');
    }

    var newBoard = board.place(col, row, color);
    final placedIndex = newBoard.indexOf(col, row);
    final opponent = color.opponent;

    final captured = <int>{};
    for (final n in newBoard.neighborsOf(placedIndex)) {
      if (newBoard.stoneAtIndex(n) == opponent) {
        final group = newBoard.groupAt(n);
        if (group.liberties.isEmpty) {
          captured.addAll(group.stones);
        }
      }
    }
    if (captured.isNotEmpty) {
      newBoard = newBoard.removeStones(captured);
    }

    final ownGroup = newBoard.groupAt(placedIndex);
    if (ownGroup.liberties.isEmpty) {
      throw const IllegalMoveException('suicide');
    }

    if (forbiddenHashes.contains(newBoard.zobristHash)) {
      throw const IllegalMoveException('positional superko violation');
    }

    return MoveOutcome(newBoard, captured);
  }

  /// Same legality check as [play] but returns a bool instead of throwing.
  /// Convenient for AI move generation.
  static bool isLegal({
    required Board board,
    required int col,
    required int row,
    required Stone color,
    required Set<int> forbiddenHashes,
  }) {
    try {
      play(
        board: board,
        col: col,
        row: row,
        color: color,
        forbiddenHashes: forbiddenHashes,
      );
      return true;
    } on IllegalMoveException {
      return false;
    }
  }
}
