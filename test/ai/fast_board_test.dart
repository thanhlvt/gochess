import 'dart:math' as math;

import 'package:flutter_test/flutter_test.dart';
import 'package:gochess/ai/easy_ai.dart';
import 'package:gochess/ai/fast_board.dart';
import 'package:gochess/core/board.dart';
import 'package:gochess/core/game.dart';

void main() {
  test('fromBoard/toCoreBoard round-trip preserves every stone', () {
    final board = Board.empty(9)
        .place(0, 0, Stone.black)
        .place(1, 0, Stone.white)
        .place(4, 4, Stone.black);
    final fast = FastBoard.fromBoard(board);
    final back = fast.toCoreBoard();
    for (var i = 0; i < board.pointCount; i++) {
      expect(back.stoneAtIndex(i), board.stoneAtIndex(i));
    }
  });

  test('play() captures exactly like core GoRules for a simple capture', () {
    // White stone at (1,1) with one liberty at (2,1); black fills it.
    final core = Board.empty(5)
        .place(1, 0, Stone.black)
        .place(0, 1, Stone.black)
        .place(1, 1, Stone.white)
        .place(1, 2, Stone.black);
    final fast = FastBoard.fromBoard(core);

    final captured = fast.play(2, 1, FastBoard.black);
    expect(captured, {fast.indexOf(1, 1)});
    expect(fast.stones[fast.indexOf(1, 1)], FastBoard.empty);
    expect(fast.stones[fast.indexOf(2, 1)], FastBoard.black);
  });

  test('play() rejects suicide and leaves the board unchanged', () {
    final core = Board.empty(3)
        .place(1, 0, Stone.white)
        .place(0, 1, Stone.white)
        .place(2, 1, Stone.white)
        .place(1, 2, Stone.white);
    final fast = FastBoard.fromBoard(core);
    final before = List.of(fast.stones);

    final result = fast.play(1, 1, FastBoard.black);
    expect(result, isNull);
    expect(fast.stones, before);
  });

  test('play() respects the simple-ko point', () {
    final fast = FastBoard(5);
    // Reuses the ko diamond from rules_test.dart, padded so the two
    // flanking white stones keep their own liberties.
    final layout = <(int, int, int)>[
      (2, 1, FastBoard.black),
      (3, 1, FastBoard.black),
      (4, 1, FastBoard.white),
      (3, 2, FastBoard.white), // the ko stone
      (3, 3, FastBoard.black),
      (4, 3, FastBoard.white),
      (2, 2, FastBoard.black),
    ];
    for (final (c, r, color) in layout) {
      fast.play(c, r, color);
    }

    final captured = fast.play(4, 2, FastBoard.black);
    expect(captured, {fast.indexOf(3, 2)});

    // Immediately retaking is forbidden via the caller-supplied ko point
    // (the point black's capturing stone just vacated, i.e. (3,2) itself).
    final blocked = fast.play(
      3,
      2,
      FastBoard.white,
      koPoint: fast.indexOf(3, 2),
    );
    expect(blocked, isNull);

    // Without the ko point supplied, the same recapture is allowed (the
    // caller is responsible for tracking/clearing it - FastBoard itself
    // has no memory of ko across calls).
    final allowed = fast.play(3, 2, FastBoard.white);
    expect(allowed, {fast.indexOf(4, 2)});
  });

  test('random Easy-vs-Easy games replay identically on FastBoard', () async {
    final easy = EasyAi(random: math.Random(7));
    final game = Game(boardSize: 9);
    final fast = FastBoard(9);

    for (var i = 0; i < 80; i++) {
      if (game.current.phase != GamePhase.playing) break;
      final move = await easy.genMove(
        game.current,
        const Duration(milliseconds: 1),
      );
      if (move.isPass) {
        game.pass();
        continue;
      }
      game.playMove(move.col!, move.row!);
      final captured = fast.play(
        move.col!,
        move.row!,
        move.color == Stone.black ? FastBoard.black : FastBoard.white,
      );
      expect(
        captured,
        isNotNull,
        reason: 'move legal in core Game must also be legal on FastBoard',
      );

      for (var idx = 0; idx < fast.stones.length; idx++) {
        final expected = switch (game.current.board.stoneAtIndex(idx)) {
          Stone.empty => FastBoard.empty,
          Stone.black => FastBoard.black,
          Stone.white => FastBoard.white,
        };
        expect(
          fast.stones[idx],
          expected,
          reason: 'mismatch at index $idx after move $i',
        );
      }
    }
  });
}
