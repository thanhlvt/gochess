import 'package:flutter_test/flutter_test.dart';
import 'package:gochess/core/board.dart';
import 'package:gochess/core/rules.dart';

import 'test_helpers.dart';

void main() {
  group('capture', () {
    test('captures a single stone when its last liberty is filled', () {
      final board = parseBoard('''
        . B .
        B W .
        . B .
      ''');
      final outcome = GoRules.play(
        board: board,
        col: 2,
        row: 1,
        color: Stone.black,
        forbiddenHashes: {},
      );
      expect(outcome.captured, {board.indexOf(1, 1)});
      expect(outcome.board.stoneAt(1, 1), Stone.empty);
      expect(outcome.board.stoneAt(2, 1), Stone.black);
    });

    test('captures a whole multi-stone group at once', () {
      final board = parseBoard('''
        . B B .
        B W W .
        . B B .
        . . . .
      ''');
      final outcome = GoRules.play(
        board: board,
        col: 3,
        row: 1,
        color: Stone.black,
        forbiddenHashes: {},
      );
      expect(outcome.captured, {board.indexOf(1, 1), board.indexOf(2, 1)});
      expect(outcome.board.stoneAt(1, 1), Stone.empty);
      expect(outcome.board.stoneAt(2, 1), Stone.empty);
    });

    test('captures a corner stone with only two liberties total', () {
      final board = parseBoard('''
        W B .
        . . .
        . . .
      ''');
      final outcome = GoRules.play(
        board: board,
        col: 0,
        row: 1,
        color: Stone.black,
        forbiddenHashes: {},
      );
      expect(outcome.captured, {board.indexOf(0, 0)});
      expect(outcome.board.stoneAt(0, 0), Stone.empty);
    });
  });

  group('suicide', () {
    test('rejects a single stone with no liberties and no capture', () {
      final board = parseBoard('''
        . W .
        W . W
        . W .
      ''');
      expect(
        () => GoRules.play(
          board: board,
          col: 1,
          row: 1,
          color: Stone.black,
          forbiddenHashes: {},
        ),
        throwsA(isA<IllegalMoveException>()),
      );
    });

    test('rejects a move that leaves the *whole connected group* at zero '
        'liberties (group suicide, not just the new stone)', () {
      final board = parseBoard('''
        . W W
        W B .
        . W W
      ''');
      expect(
        () => GoRules.play(
          board: board,
          col: 2,
          row: 1,
          color: Stone.black,
          forbiddenHashes: {},
        ),
        throwsA(isA<IllegalMoveException>()),
      );
    });

    test('allows connecting into a group that has liberties elsewhere, even '
        'though the new stone itself has none of its own (regression for '
        'counting liberties per-stone instead of per-group)', () {
      final board = parseBoard('''
        W B .
        W . W
        . W .
      ''');
      final outcome = GoRules.play(
        board: board,
        col: 1,
        row: 1,
        color: Stone.black,
        forbiddenHashes: {},
      );
      expect(outcome.captured, isEmpty);
      expect(outcome.board.stoneAt(1, 1), Stone.black);
    });
  });

  group('capture takes priority over suicide', () {
    test('a move with zero liberties of its own is legal if it captures', () {
      // Two white stones share (0,0) as their only liberty. Black plays
      // (0,0): pre-capture it would have zero liberties (both neighbors are
      // the white stones about to die), but since capture is resolved
      // first, both white stones vanish and black ends up with liberties.
      final board = parseBoard('''
        . W
        W B
      ''');
      final outcome = GoRules.play(
        board: board,
        col: 0,
        row: 0,
        color: Stone.black,
        forbiddenHashes: {},
      );
      expect(outcome.captured, {board.indexOf(1, 0), board.indexOf(0, 1)});
      expect(outcome.board.stoneAt(0, 0), Stone.black);
      expect(outcome.board.stoneAt(1, 0), Stone.empty);
      expect(outcome.board.stoneAt(0, 1), Stone.empty);
    });
  });

  group('simple ko', () {
    // Classic ko diamond, padded with a blank row/column on two sides so
    // the two flanking white stones ((4,1) and (4,3)) each keep a liberty
    // of their own and aren't incidentally captured too. Black is about to
    // capture the lone white stone at (3,2) by playing its last liberty
    // (4,2).
    final start = parseBoard('''
      . . . . .
      . . B B W
      . . B W .
      . . . B W
      . . . . .
    ''');

    test(
      'immediate recapture is rejected (would repeat the prior position)',
      () {
        final afterBlackCaptures = GoRules.play(
          board: start,
          col: 4,
          row: 2,
          color: Stone.black,
          forbiddenHashes: {start.zobristHash},
        );
        expect(afterBlackCaptures.captured, {start.indexOf(3, 2)});

        final forbidden = {
          start.zobristHash,
          afterBlackCaptures.board.zobristHash,
        };
        expect(
          () => GoRules.play(
            board: afterBlackCaptures.board,
            col: 3,
            row: 2,
            color: Stone.white,
            forbiddenHashes: forbidden,
          ),
          throwsA(isA<IllegalMoveException>()),
        );
      },
    );

    test('recapture is legal once each side has played elsewhere first', () {
      final hashes = {start.zobristHash};

      final afterBlackCaptures = GoRules.play(
        board: start,
        col: 4,
        row: 2,
        color: Stone.black,
        forbiddenHashes: hashes,
      );
      hashes.add(afterBlackCaptures.board.zobristHash);

      final afterWhiteTenuki = GoRules.play(
        board: afterBlackCaptures.board,
        col: 0,
        row: 0,
        color: Stone.white,
        forbiddenHashes: hashes,
      );
      hashes.add(afterWhiteTenuki.board.zobristHash);

      final afterBlackTenuki = GoRules.play(
        board: afterWhiteTenuki.board,
        col: 0,
        row: 4,
        color: Stone.black,
        forbiddenHashes: hashes,
      );
      hashes.add(afterBlackTenuki.board.zobristHash);

      // White can now retake the ko: the board differs from every earlier
      // position because of the two tenuki stones, so it's not a repeat.
      final retake = GoRules.play(
        board: afterBlackTenuki.board,
        col: 3,
        row: 2,
        color: Stone.white,
        forbiddenHashes: hashes,
      );
      expect(retake.captured, {afterBlackTenuki.board.indexOf(4, 2)});
      expect(hashes.contains(retake.board.zobristHash), isFalse);
    });
  });

  group('snapback', () {
    test('capturing back immediately is legal when it captures a bigger, '
        'genuinely different group (not a repeated position)', () {
      // A single white stone in the middle of an otherwise-solid black
      // board, its only liberty at the one remaining empty point.
      final board = parseBoard('''
        B B B B
        B B B B
        B B W B
        B B . B
      ''');
      final whiteGroup = board.groupAt(board.indexOf(2, 2));
      expect(whiteGroup.liberties, {board.indexOf(2, 3)});

      // Black fills that liberty, capturing the lone white stone. The
      // resulting solid black mass now has exactly one liberty: the point
      // just vacated.
      final afterBlackCaptures = GoRules.play(
        board: board,
        col: 2,
        row: 3,
        color: Stone.black,
        forbiddenHashes: {board.zobristHash},
      );
      expect(afterBlackCaptures.captured, {board.indexOf(2, 2)});
      final blackGroup = afterBlackCaptures.board.groupAt(
        afterBlackCaptures.board.indexOf(0, 0),
      );
      expect(blackGroup.stones.length, 15);
      expect(blackGroup.liberties, {afterBlackCaptures.board.indexOf(2, 2)});

      // White immediately plays back into that very point - captures the
      // entire 15-stone group in one snapback, and this is *not* a superko
      // violation: the resulting board (one lone white stone) has never
      // occurred before.
      final forbidden = {
        board.zobristHash,
        afterBlackCaptures.board.zobristHash,
      };
      final snapback = GoRules.play(
        board: afterBlackCaptures.board,
        col: 2,
        row: 2,
        color: Stone.white,
        forbiddenHashes: forbidden,
      );
      expect(snapback.captured.length, 15);
      expect(snapback.board.countStones(Stone.black), 0);
      expect(snapback.board.countStones(Stone.white), 1);
      expect(snapback.board.stoneAt(2, 2), Stone.white);
    });
  });

  group(
    'positional superko checks the entire history, not just the last move',
    () {
      test('rejects recreating an older position even when it is not the most'
          ' recently seen one', () {
        final board = parseBoard('''
        W B .
        . . .
        . . .
      ''');
        // Black captures the corner white stone -> a known resulting hash.
        final afterCapture = GoRules.play(
          board: board,
          col: 0,
          row: 1,
          color: Stone.black,
          forbiddenHashes: {},
        );
        final oldHash = afterCapture.board.zobristHash;

        // Simulate that hash being buried among several newer ones in the
        // set GoRules.play is asked to check against.
        final forbidden = <int>{
          board.zobristHash,
          oldHash,
          board.zobristHash ^ 0x1234,
          board.zobristHash ^ 0x5678,
        };

        // Replaying the exact same capture from the exact same starting
        // board must still be rejected, because its resulting hash (oldHash)
        // is present in the set -- membership is what matters, not recency.
        expect(
          () => GoRules.play(
            board: board,
            col: 0,
            row: 1,
            color: Stone.black,
            forbiddenHashes: forbidden,
          ),
          throwsA(isA<IllegalMoveException>()),
        );
      });
    },
  );

  group('isLegal', () {
    test('returns false instead of throwing for an illegal move', () {
      final board = parseBoard('''
        . W .
        W . W
        . W .
      ''');
      expect(
        GoRules.isLegal(
          board: board,
          col: 1,
          row: 1,
          color: Stone.black,
          forbiddenHashes: {},
        ),
        isFalse,
      );
    });

    test('returns true for a legal move', () {
      final board = Board.empty(9);
      expect(
        GoRules.isLegal(
          board: board,
          col: 4,
          row: 4,
          color: Stone.black,
          forbiddenHashes: {},
        ),
        isTrue,
      );
    });
  });
}
