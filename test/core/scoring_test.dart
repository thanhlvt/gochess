import 'package:flutter_test/flutter_test.dart';
import 'package:gochess/core/board.dart';
import 'package:gochess/core/scoring.dart';

import 'test_helpers.dart';

void main() {
  // A 9x9 position with a known, hand-verified answer: a black wall on
  // column 1 and a white wall on column 7 split the board into black
  // territory (col 0), neutral dame (cols 2-6), and white territory (col
  // 8). A lone white stone at (0,0) sits inside black's area with a real
  // liberty (so it isn't auto-captured) but must be marked dead to score
  // correctly - exercising the manual dead-stone marking flow.
  Board buildBoard() {
    var board = Board.empty(9);
    board = board.place(0, 0, Stone.white); // intruder, to be marked dead
    for (var row = 0; row < 9; row++) {
      board = board.place(1, row, Stone.black);
      board = board.place(7, row, Stone.white);
    }
    return board;
  }

  test('Chinese scoring: alive stones + territory, dead stone excluded', () {
    final board = buildBoard();
    final dead = {board.indexOf(0, 0)};

    final result = Scoring.score(
      board: board,
      deadStones: dead,
      rule: ScoringRule.chinese,
      komi: 6.5,
      prisoners: const {Stone.black: 0, Stone.white: 0},
    );

    expect(result.blackTerritory.length, 9); // all of col 0
    expect(result.whiteTerritory.length, 9); // all of col 8
    expect(result.dame.length, 45); // cols 2-6, 9 rows each
    expect(result.blackScore, 18.0); // 9 alive + 9 territory
    expect(result.whiteScore, 24.5); // 9 alive + 9 territory + 6.5 komi
    expect(result.winner, Stone.white);
    expect(result.toResultString(), 'W+6.5');
  });

  test('Japanese scoring: territory + prisoners (captures + dead stones)', () {
    final board = buildBoard();
    final dead = {board.indexOf(0, 0)};

    final result = Scoring.score(
      board: board,
      deadStones: dead,
      rule: ScoringRule.japanese,
      komi: 6.5,
      prisoners: const {Stone.black: 2, Stone.white: 1},
    );

    // black prisoners = 2 captured-in-play + 1 dead white stone = 3
    // white prisoners = 1 captured-in-play + 0 dead black stones = 1
    expect(result.blackScore, 12.0); // 9 territory + 3 prisoners
    expect(result.whiteScore, 16.5); // 9 territory + 1 prisoner + 6.5 komi
    expect(result.winner, Stone.white);
    expect(result.toResultString(), 'W+4.5');
  });

  test('a region touching both colors is dame, not territory', () {
    final board = parseBoard('''
      . B . W .
      . B . W .
      . B . W .
      . B . W .
      . B . W .
    ''');
    final territory = Scoring.floodFillTerritory(board, {});
    // Column 0 borders only black (edge + black wall).
    expect(territory.blackTerritory, {
      for (var row = 0; row < 5; row++) board.indexOf(0, row),
    });
    // Column 2 (between the two walls) touches both colors -> dame.
    expect(territory.dame, {
      for (var row = 0; row < 5; row++) board.indexOf(2, row),
    });
    // Column 4 borders only white.
    expect(territory.whiteTerritory, {
      for (var row = 0; row < 5; row++) board.indexOf(4, row),
    });
  });

  test('toResultString formats a draw and fractional/whole margins', () {
    const draw = ScoreResult(
      blackScore: 10,
      whiteScore: 10,
      blackTerritory: {},
      whiteTerritory: {},
      dame: {},
    );
    expect(draw.toResultString(), 'Draw');

    const wholeMargin = ScoreResult(
      blackScore: 12,
      whiteScore: 5,
      blackTerritory: {},
      whiteTerritory: {},
      dame: {},
    );
    expect(wholeMargin.toResultString(), 'B+7');

    const fractionalMargin = ScoreResult(
      blackScore: 10,
      whiteScore: 13.5,
      blackTerritory: {},
      whiteTerritory: {},
      dame: {},
    );
    expect(fractionalMargin.toResultString(), 'W+3.5');
  });
}
