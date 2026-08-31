import 'dart:math' as math;

import 'package:flutter_test/flutter_test.dart';
import 'package:gochess/ai/easy_ai.dart';
import 'package:gochess/core/board.dart';
import 'package:gochess/core/game.dart';
import 'package:gochess/core/rules.dart';

import '../core/test_helpers.dart';

void main() {
  group('isLikelyRealEye', () {
    test('a point fully surrounded orthogonally+diagonally is a real eye', () {
      final board = parseBoard('''
        B B B
        B . B
        B B B
      ''');
      expect(isLikelyRealEye(board, 1, 1, Stone.black), isTrue);
    });

    test('an interior point tolerates exactly one enemy diagonal', () {
      final board = parseBoard('''
        B B B
        B . B
        W B B
      ''');
      expect(isLikelyRealEye(board, 1, 1, Stone.black), isTrue);
    });

    test('an interior point with two enemy diagonals is not a real eye', () {
      final board = parseBoard('''
        W B B
        B . B
        W B B
      ''');
      expect(isLikelyRealEye(board, 1, 1, Stone.black), isFalse);
    });

    test('an edge point needs *all* diagonals friendly (zero tolerance)', () {
      final board = parseBoard('''
        B . B
        W B B
        . . .
      ''');
      expect(isLikelyRealEye(board, 1, 0, Stone.black), isFalse);
    });

    test('a non-empty point is never a real eye', () {
      final board = parseBoard('''
        B B
        B B
      ''');
      expect(isLikelyRealEye(board, 0, 0, Stone.black), isFalse);
    });
  });

  group('EasyAi', () {
    test('captures an opponent group in atari when possible', () async {
      // White at (1,1) has exactly one liberty, at (2,1).
      final board = parseBoard('''
        . B .
        B W .
        . B .
      ''');
      final game = _gameWithBoard(board, Stone.black);
      final ai = EasyAi(random: math.Random(1));
      final move = await ai.genMove(game, const Duration(milliseconds: 10));
      expect(move.isPlay, isTrue);
      expect(move.col, 2);
      expect(move.row, 1);
    });

    test('never plays into its own real eye', () async {
      final board = parseBoard('''
        B B B
        B . B
        B B B
      ''');
      final game = _gameWithBoard(board, Stone.black);
      final ai = EasyAi(random: math.Random(2));
      final move = await ai.genMove(game, const Duration(milliseconds: 10));
      // The only empty point is black's own eye -> nothing legal to play
      // that doesn't destroy it, so Easy must pass.
      expect(move.isPass, isTrue);
    });

    test('passes when the only empty points are the opponent\'s two eyes '
        '(both would be suicide - a two-eyed group can\'t be captured by '
        'filling just one)', () async {
      final board = parseBoard('''
        B B B B B
        B . B . B
        B B B B B
        B B B B B
        B B B B B
      ''');
      final game = _gameWithBoard(board, Stone.white);
      final ai = EasyAi(random: math.Random(3));
      final move = await ai.genMove(game, const Duration(milliseconds: 10));
      expect(move.isPass, isTrue);
    });

    test('always returns a legal move on an empty board', () async {
      final game = Game(boardSize: 9);
      final ai = EasyAi(random: math.Random(4));
      final move = await ai.genMove(
        game.current,
        const Duration(milliseconds: 10),
      );
      expect(move.isPlay, isTrue);
      expect(
        GoRules.isLegal(
          board: game.current.board,
          col: move.col!,
          row: move.row!,
          color: Stone.black,
          forbiddenHashes: game.current.positionHashes,
        ),
        isTrue,
      );
    });
  });
}

/// Builds a minimal [GameState]-bearing [Game] wrapper positioned at
/// [board] with [toMove] to move, for tests that only care about a single
/// decision point rather than a full game history.
GameState _gameWithBoard(Board board, Stone toMove) {
  return GameState(
    board: board,
    toMove: toMove,
    lastMove: null,
    lastCaptured: const {},
    consecutivePasses: 0,
    phase: GamePhase.playing,
    prisoners: const {Stone.black: 0, Stone.white: 0},
    deadStones: const {},
    resignedBy: null,
    positionHashes: {board.zobristHash},
  );
}
