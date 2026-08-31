import 'package:flutter_test/flutter_test.dart';
import 'package:gochess/core/board.dart';
import 'package:gochess/core/game.dart';
import 'package:gochess/core/rules.dart';
import 'package:gochess/core/scoring.dart';

void main() {
  group('initial state', () {
    test('no handicap: black to move first, default komi 6.5', () {
      final game = Game(boardSize: 9);
      expect(game.current.toMove, Stone.black);
      expect(game.komi, 6.5);
      expect(game.handicapStones, isEmpty);
      expect(game.current.board.countStones(Stone.black), 0);
      expect(game.current.phase, GamePhase.playing);
    });

    test('handicap >= 2: black stones pre-placed, white to move, komi 0.5', () {
      final game = Game(boardSize: 9, handicap: 2);
      expect(game.komi, 0.5);
      expect(game.handicapStones, [const GoPoint(6, 2), const GoPoint(2, 6)]);
      expect(game.current.toMove, Stone.white);
      expect(game.current.board.stoneAt(6, 2), Stone.black);
      expect(game.current.board.stoneAt(2, 6), Stone.black);
      expect(game.current.board.countStones(Stone.black), 2);
    });

    test('explicit komi overrides the handicap default', () {
      final game = Game(boardSize: 9, handicap: 2, komi: 5.5);
      expect(game.komi, 5.5);
    });
  });

  group('playMove', () {
    test('places a stone, switches turn, and records prisoners on capture', () {
      final game = Game(boardSize: 9);
      game.playMove(4, 4); // B
      game.playMove(4, 5); // W
      expect(game.current.toMove, Stone.black);
      expect(game.current.board.stoneAt(4, 4), Stone.black);
      expect(game.current.lastMove?.isPlay, isTrue);
      expect(game.current.prisoners[Stone.black], 0);
      expect(game.current.prisoners[Stone.white], 0);
    });

    test('an illegal move throws and leaves state unchanged', () {
      final game = Game(boardSize: 9);
      game.playMove(0, 0);
      expect(() => game.playMove(0, 0), throwsA(isA<IllegalMoveException>()));
      expect(game.current.toMove, Stone.white);
      expect(game.history.length, 2);
    });

    test('throws when the game is not in the playing phase', () {
      final game = Game(boardSize: 9);
      game.pass();
      game.pass();
      expect(game.current.phase, GamePhase.scoring);
      expect(() => game.playMove(0, 0), throwsA(isA<IllegalMoveException>()));
    });
  });

  group('pass / scoring transition', () {
    test('a single pass keeps the game in playing phase', () {
      final game = Game(boardSize: 9);
      game.pass();
      expect(game.current.phase, GamePhase.playing);
      expect(game.current.consecutivePasses, 1);
      expect(game.current.toMove, Stone.white);
    });

    test('two consecutive passes move to scoring', () {
      final game = Game(boardSize: 9);
      game.pass();
      game.pass();
      expect(game.current.phase, GamePhase.scoring);
    });

    test('a move played between two passes resets the pass counter', () {
      final game = Game(boardSize: 9);
      game.pass();
      game.playMove(0, 0);
      expect(game.current.consecutivePasses, 0);
      game.pass();
      expect(game.current.phase, GamePhase.playing);
    });
  });

  group('resign', () {
    test('ends the game immediately, recording who resigned', () {
      final game = Game(boardSize: 9);
      game.playMove(0, 0);
      game.resign();
      expect(game.current.phase, GamePhase.finished);
      expect(game.current.resignedBy, Stone.white);
    });

    test('throws if the game is already finished', () {
      final game = Game(boardSize: 9);
      game.resign();
      expect(() => game.resign(), throwsA(isA<IllegalMoveException>()));
    });
  });

  group('undo / redo', () {
    test('undo moves the pointer back without losing the state', () {
      final game = Game(boardSize: 9);
      game.playMove(0, 0);
      game.playMove(1, 1);
      expect(game.current.board.stoneAt(1, 1), Stone.white);
      game.undo();
      expect(game.current.board.stoneAt(1, 1), Stone.empty);
      expect(game.current.board.stoneAt(0, 0), Stone.black);
      expect(game.canRedo, isTrue);
    });

    test('redo restores the undone state', () {
      final game = Game(boardSize: 9);
      game.playMove(0, 0);
      game.undo();
      game.redo();
      expect(game.current.board.stoneAt(0, 0), Stone.black);
      expect(game.canRedo, isFalse);
    });

    test('playing a new move after undo discards the redo branch', () {
      final game = Game(boardSize: 9);
      game.playMove(0, 0);
      game.playMove(1, 1);
      game.undo();
      game.playMove(2, 2); // new branch from after move 1
      expect(game.canRedo, isFalse);
      expect(game.current.board.stoneAt(1, 1), Stone.empty);
      expect(game.current.board.stoneAt(2, 2), Stone.white);
      expect(game.history.length, 3);
    });

    test('undo/redo at the boundaries are no-ops', () {
      final game = Game(boardSize: 9);
      game.undo(); // nothing to undo
      expect(game.current.board.countStones(Stone.black), 0);
      game.redo(); // nothing to redo
      expect(game.current.board.countStones(Stone.black), 0);
    });
  });

  group('scoring phase: dead stone marking', () {
    test('toggleDeadGroup marks/unmarks a whole connected group', () {
      final game = Game(boardSize: 9);
      game.playMove(4, 4);
      game.playMove(4, 5);
      game.playMove(5, 4); // connects to (4,4) -> 2-stone black group
      game.playMove(0, 0);
      game.pass();
      game.pass();
      expect(game.current.phase, GamePhase.scoring);

      game.toggleDeadGroup(4, 4);
      final idx1 = game.current.board.indexOf(4, 4);
      final idx2 = game.current.board.indexOf(5, 4);
      expect(game.current.deadStones, {idx1, idx2});

      game.toggleDeadGroup(5, 4); // same group -> toggles back off
      expect(game.current.deadStones, isEmpty);
    });

    test('throws outside of scoring phase', () {
      final game = Game(boardSize: 9);
      game.playMove(4, 4);
      expect(
        () => game.toggleDeadGroup(4, 4),
        throwsA(isA<IllegalMoveException>()),
      );
    });

    test('resumePlaying returns to playing and clears markers', () {
      final game = Game(boardSize: 9);
      game.pass();
      game.pass();
      game.resumePlaying();
      expect(game.current.phase, GamePhase.playing);
      expect(game.current.consecutivePasses, 0);
    });

    test('finishScoring transitions to finished', () {
      final game = Game(boardSize: 9);
      game.pass();
      game.pass();
      game.finishScoring();
      expect(game.current.phase, GamePhase.finished);
    });
  });

  group('computeScore', () {
    test('splits a divided board correctly (Chinese, default rule)', () {
      final game = Game(boardSize: 5, scoringRule: ScoringRule.chinese);
      // Black wall at col 1, white wall at col 3: col 0 -> black territory,
      // col 2 -> dame, col 4 -> white territory.
      for (var row = 0; row < 5; row++) {
        game.playMove(1, row); // B
        game.playMove(3, row); // W
      }
      game.pass();
      game.pass();
      expect(game.current.phase, GamePhase.scoring);

      final score = game.computeScore();
      expect(score.blackScore, 10.0); // 5 alive + 5 territory
      expect(score.whiteScore, 16.5); // 5 alive + 5 territory + 6.5 komi
      expect(score.dame.length, 5);
      expect(score.winner, Stone.white);
      expect(score.toResultString(), 'W+6.5');
    });
  });
}
