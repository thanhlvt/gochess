import 'package:flutter_test/flutter_test.dart';
import 'package:gochess/core/board.dart';

import 'test_helpers.dart';

void main() {
  group('Board basics', () {
    test('empty board has all empty points and zero hash', () {
      final board = Board.empty(9);
      expect(board.pointCount, 81);
      for (var i = 0; i < board.pointCount; i++) {
        expect(board.stoneAtIndex(i), Stone.empty);
      }
      expect(board.zobristHash, 0);
    });

    test('place and stoneAt round-trip', () {
      final board = Board.empty(9).place(3, 4, Stone.black);
      expect(board.stoneAt(3, 4), Stone.black);
      expect(board.stoneAt(4, 3), Stone.empty);
    });

    test('place does not mutate the original board', () {
      final empty = Board.empty(5);
      final placed = empty.place(0, 0, Stone.white);
      expect(empty.stoneAt(0, 0), Stone.empty);
      expect(placed.stoneAt(0, 0), Stone.white);
    });

    test('isOnBoard respects bounds', () {
      final board = Board.empty(9);
      expect(board.isOnBoard(0, 0), isTrue);
      expect(board.isOnBoard(8, 8), isTrue);
      expect(board.isOnBoard(-1, 0), isFalse);
      expect(board.isOnBoard(9, 0), isFalse);
      expect(board.isOnBoard(0, 9), isFalse);
    });

    test('neighborsOf: corner has 2, edge has 3, interior has 4', () {
      final board = Board.empty(9);
      expect(board.neighborsOf(board.indexOf(0, 0)).length, 2);
      expect(board.neighborsOf(board.indexOf(8, 8)).length, 2);
      expect(board.neighborsOf(board.indexOf(0, 4)).length, 3);
      expect(board.neighborsOf(board.indexOf(4, 4)).length, 4);
    });

    test('countStones counts only the requested color', () {
      final board = parseBoard('''
        . B W
        B B .
        . . W
      ''');
      expect(board.countStones(Stone.black), 3);
      expect(board.countStones(Stone.white), 2);
      expect(board.countStones(Stone.empty), 4);
    });
  });

  group('groupAt', () {
    test('single stone: liberties are its empty neighbors', () {
      final board = parseBoard('''
        . . .
        . B .
        . . .
      ''');
      final group = board.groupAt(board.indexOf(1, 1));
      expect(group.stones, {board.indexOf(1, 1)});
      expect(group.liberties.length, 4);
    });

    test('connected group merges stones and unions liberties', () {
      final board = parseBoard('''
        . B .
        W B B
        . . .
      ''');
      final group = board.groupAt(board.indexOf(1, 0));
      expect(group.stones, {
        board.indexOf(1, 0),
        board.indexOf(1, 1),
        board.indexOf(2, 1),
      });
      // Liberties: (0,0) (2,0) (1,2) (2,2) -- (0,1) is White, not a liberty.
      expect(group.liberties.length, 4);
      expect(group.liberties.contains(board.indexOf(0, 1)), isFalse);
    });

    test('diagonal stones are not connected', () {
      final board = parseBoard('''
        B .
        . B
      ''');
      final group = board.groupAt(board.indexOf(0, 0));
      expect(group.stones, {board.indexOf(0, 0)});
    });
  });

  group('removeStones', () {
    test('clears the given indices and restores the hash', () {
      final empty = Board.empty(5);
      final idx = empty.indexOf(2, 2);
      final placed = empty.place(2, 2, Stone.black);
      final removed = placed.removeStones([idx]);
      expect(removed.stoneAtIndex(idx), Stone.empty);
      expect(removed.zobristHash, empty.zobristHash);
    });

    test('ignores indices that are already empty', () {
      final board = Board.empty(5).place(1, 1, Stone.black);
      final idx = board.indexOf(0, 0);
      final result = board.removeStones([idx]);
      expect(result.zobristHash, board.zobristHash);
    });
  });

  group('Zobrist hashing', () {
    test('same final position hashes the same regardless of move order', () {
      var boardA = Board.empty(5);
      boardA = boardA.place(0, 0, Stone.black);
      boardA = boardA.place(1, 1, Stone.white);
      boardA = boardA.place(2, 2, Stone.black);

      var boardB = Board.empty(5);
      boardB = boardB.place(2, 2, Stone.black);
      boardB = boardB.place(0, 0, Stone.black);
      boardB = boardB.place(1, 1, Stone.white);

      expect(boardA.zobristHash, boardB.zobristHash);
    });

    test('different positions hash differently (no collision in practice)', () {
      final a = Board.empty(5).place(0, 0, Stone.black);
      final b = Board.empty(5).place(0, 0, Stone.white);
      final c = Board.empty(5).place(1, 0, Stone.black);
      expect(a.zobristHash, isNot(b.zobristHash));
      expect(a.zobristHash, isNot(c.zobristHash));
    });

    test('different board sizes use independent tables', () {
      final a = Board.empty(9).place(0, 0, Stone.black);
      final b = Board.empty(13).place(0, 0, Stone.black);
      expect(a.zobristHash, isNot(b.zobristHash));
    });
  });

  group('parseBoard helper', () {
    test('parses a diagram back into the expected stones', () {
      final board = parseBoard('''
        . B W .
        . B W .
        . . . .
        . . . .
      ''');
      expect(board.size, 4);
      expect(board.stoneAt(1, 0), Stone.black);
      expect(board.stoneAt(2, 0), Stone.white);
      expect(board.stoneAt(0, 0), Stone.empty);
    });
  });
}
