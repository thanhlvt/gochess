import 'package:flutter_test/flutter_test.dart';
import 'package:gochess/core/board.dart';
import 'package:gochess/core/game.dart';
import 'package:gochess/core/scoring.dart';
import 'package:gochess/core/sgf.dart';

void main() {
  test('round-trips settings, handicap stones, and full move history', () {
    final game = Game(
      boardSize: 9,
      handicap: 2,
      scoringRule: ScoringRule.japanese,
    );
    game.playMove(0, 0); // W (white moves first with handicap)
    game.playMove(4, 4); // B
    game.pass(); // W passes once (not two in a row -> still playing)
    game.playMove(2, 2); // B

    final sgf = gameToSgf(game);
    final reloaded = gameFromSgf(sgf);

    expect(reloaded.boardSize, game.boardSize);
    expect(reloaded.komi, game.komi);
    expect(reloaded.handicap, game.handicap);
    expect(reloaded.scoringRule, game.scoringRule);
    expect(reloaded.handicapStones, game.handicapStones);
    expect(reloaded.history.length, game.history.length);
    expect(reloaded.current.toMove, game.current.toMove);
    expect(reloaded.current.board.zobristHash, game.current.board.zobristHash);
    for (var i = 0; i < game.current.board.pointCount; i++) {
      expect(
        reloaded.current.board.stoneAtIndex(i),
        game.current.board.stoneAtIndex(i),
      );
    }
  });

  test('round-trips a game with no handicap and a capture', () {
    final game = Game(boardSize: 5);
    game.playMove(1, 0); // B
    game.playMove(0, 0); // W, 1 liberty left at (0,1)
    game.playMove(0, 1); // B captures white at (0,0)

    final sgf = gameToSgf(game);
    expect(sgf.contains('HA'), isFalse); // no AB/HA block for handicap 0
    expect(sgf.contains('AB'), isFalse);

    final reloaded = gameFromSgf(sgf);
    expect(reloaded.current.board.stoneAt(0, 0), Stone.empty);
    expect(reloaded.current.board.stoneAt(0, 1), Stone.black);
    expect(reloaded.current.board.zobristHash, game.current.board.zobristHash);
  });

  test('a pass is serialized as an empty move value and parses back', () {
    final game = Game(boardSize: 9);
    game.playMove(4, 4);
    game.pass();
    game.playMove(2, 2);

    final sgf = gameToSgf(game);
    expect(sgf.contains(';W[]'), isTrue);

    final reloaded = gameFromSgf(sgf);
    expect(reloaded.current.consecutivePasses, 0);
    expect(reloaded.history.length, game.history.length);
  });
}
