// Pure Dart Go board representation. No Flutter imports allowed here.
import 'dart:math';

enum Stone { empty, black, white }

extension StoneX on Stone {
  Stone get opponent {
    switch (this) {
      case Stone.black:
        return Stone.white;
      case Stone.white:
        return Stone.black;
      case Stone.empty:
        return Stone.empty;
    }
  }
}

/// A point on the board, 0-indexed as (col, row).
class GoPoint {
  final int col;
  final int row;

  const GoPoint(this.col, this.row);

  @override
  bool operator ==(Object other) =>
      other is GoPoint && other.col == col && other.row == row;

  @override
  int get hashCode => Object.hash(col, row);

  @override
  String toString() => '($col,$row)';
}

/// A connected group of same-colored stones and the set of empty points
/// adjacent to it (its liberties).
class GoGroup {
  final Stone color;
  final Set<int> stones;
  final Set<int> liberties;

  const GoGroup({
    required this.color,
    required this.stones,
    required this.liberties,
  });
}

/// Deterministic Zobrist tables, one per board size, generated once with a
/// fixed seed so hashes are reproducible across runs (required for tests).
class _Zobrist {
  static final Map<int, List<List<int>>> _tables = {};

  static List<List<int>> forSize(int size) {
    return _tables.putIfAbsent(size, () {
      final random = Random(0xC0FFEE ^ size);
      final n = size * size;
      return List.generate(n, (_) => [_next64(random), _next64(random)]);
    });
  }

  static int _next64(Random r) {
    final hi = r.nextInt(1 << 32);
    final lo = r.nextInt(1 << 32);
    return (hi << 32) | lo;
  }
}

/// Immutable Go board state. Every mutation returns a new [Board]; the
/// underlying stone list is only shared, never mutated in place after
/// construction.
class Board {
  final int size;
  final List<Stone> _stones;
  final int zobristHash;

  Board.empty(this.size)
    : _stones = List.filled(size * size, Stone.empty),
      zobristHash = 0;

  Board._(this.size, this._stones, this.zobristHash);

  int get pointCount => _stones.length;

  int indexOf(int col, int row) => row * size + col;

  GoPoint pointOf(int index) => GoPoint(index % size, index ~/ size);

  bool isOnBoard(int col, int row) =>
      col >= 0 && col < size && row >= 0 && row < size;

  Stone stoneAt(int col, int row) => _stones[indexOf(col, row)];

  Stone stoneAtIndex(int index) => _stones[index];

  int countStones(Stone color) {
    var count = 0;
    for (final s in _stones) {
      if (s == color) count++;
    }
    return count;
  }

  /// Board indices orthogonally adjacent to [index] (up/down/left/right),
  /// respecting board edges.
  List<int> neighborsOf(int index) {
    final col = index % size;
    final row = index ~/ size;
    final result = <int>[];
    if (col > 0) result.add(index - 1);
    if (col < size - 1) result.add(index + 1);
    if (row > 0) result.add(index - size);
    if (row < size - 1) result.add(index + size);
    return result;
  }

  /// Returns a new board with [color] placed at ([col], [row]). The point
  /// must be empty; this does not apply capture or suicide rules.
  Board place(int col, int row, Stone color) {
    assert(color != Stone.empty, 'cannot place an empty stone');
    final idx = indexOf(col, row);
    assert(_stones[idx] == Stone.empty, 'point is already occupied');
    final newStones = List<Stone>.of(_stones);
    newStones[idx] = color;
    final table = _Zobrist.forSize(size);
    final newHash = zobristHash ^ table[idx][color == Stone.black ? 0 : 1];
    return Board._(size, newStones, newHash);
  }

  /// Returns a new board with every stone at [indices] removed (set empty).
  /// Indices that are already empty are ignored.
  Board removeStones(Iterable<int> indices) {
    final newStones = List<Stone>.of(_stones);
    var newHash = zobristHash;
    final table = _Zobrist.forSize(size);
    for (final idx in indices) {
      final color = newStones[idx];
      if (color == Stone.empty) continue;
      newHash ^= table[idx][color == Stone.black ? 0 : 1];
      newStones[idx] = Stone.empty;
    }
    return Board._(size, newStones, newHash);
  }

  /// Flood-fills the connected group of same-colored stones touching
  /// [index] and collects the group's shared liberties. [index] must not be
  /// empty.
  GoGroup groupAt(int index) {
    final color = _stones[index];
    assert(color != Stone.empty, 'groupAt requires a non-empty point');
    final stones = <int>{index};
    final liberties = <int>{};
    final stack = <int>[index];
    while (stack.isNotEmpty) {
      final current = stack.removeLast();
      for (final n in neighborsOf(current)) {
        final s = _stones[n];
        if (s == Stone.empty) {
          liberties.add(n);
        } else if (s == color && stones.add(n)) {
          stack.add(n);
        }
      }
    }
    return GoGroup(color: color, stones: stones, liberties: liberties);
  }

  @override
  String toString() {
    final buffer = StringBuffer();
    for (var row = 0; row < size; row++) {
      for (var col = 0; col < size; col++) {
        switch (stoneAt(col, row)) {
          case Stone.empty:
            buffer.write('. ');
          case Stone.black:
            buffer.write('B ');
          case Stone.white:
            buffer.write('W ');
        }
      }
      buffer.writeln();
    }
    return buffer.toString();
  }
}
