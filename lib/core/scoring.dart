import 'board.dart';

enum ScoringRule { chinese, japanese }

/// Territory flood-fill result. An empty region belongs to a color only if
/// every stone bordering it is that color; a region touching both colors is
/// neutral (dame).
class TerritoryResult {
  final Set<int> blackTerritory;
  final Set<int> whiteTerritory;
  final Set<int> dame;

  const TerritoryResult(this.blackTerritory, this.whiteTerritory, this.dame);
}

class ScoreResult {
  final double blackScore;
  final double whiteScore;
  final Set<int> blackTerritory;
  final Set<int> whiteTerritory;
  final Set<int> dame;

  const ScoreResult({
    required this.blackScore,
    required this.whiteScore,
    required this.blackTerritory,
    required this.whiteTerritory,
    required this.dame,
  });

  Stone? get winner {
    if (blackScore == whiteScore) return null;
    return blackScore > whiteScore ? Stone.black : Stone.white;
  }

  double get margin => (blackScore - whiteScore).abs();

  /// e.g. "B+3.5", "W+7", "Draw".
  String toResultString() {
    final w = winner;
    if (w == null) return 'Draw';
    final letter = w == Stone.black ? 'B' : 'W';
    final m = margin;
    final mStr = m == m.roundToDouble()
        ? m.toStringAsFixed(0)
        : m.toStringAsFixed(1);
    return '$letter+$mStr';
  }
}

class Scoring {
  const Scoring._();

  /// Flood-fills every empty region of [board] (after removing [deadStones])
  /// and assigns it to whichever single color borders it, or to [dame] if it
  /// borders both (or neither).
  static TerritoryResult floodFillTerritory(Board board, Set<int> deadStones) {
    final effective = deadStones.isEmpty
        ? board
        : board.removeStones(deadStones);
    final visited = <int>{};
    final blackTerritory = <int>{};
    final whiteTerritory = <int>{};
    final dame = <int>{};

    for (var i = 0; i < effective.pointCount; i++) {
      if (visited.contains(i) || effective.stoneAtIndex(i) != Stone.empty) {
        continue;
      }
      final region = <int>{i};
      final borderColors = <Stone>{};
      final stack = <int>[i];
      visited.add(i);
      while (stack.isNotEmpty) {
        final current = stack.removeLast();
        for (final n in effective.neighborsOf(current)) {
          final s = effective.stoneAtIndex(n);
          if (s == Stone.empty) {
            if (visited.add(n)) {
              region.add(n);
              stack.add(n);
            }
          } else {
            borderColors.add(s);
          }
        }
      }
      if (borderColors.length == 1) {
        if (borderColors.first == Stone.black) {
          blackTerritory.addAll(region);
        } else {
          whiteTerritory.addAll(region);
        }
      } else {
        dame.addAll(region);
      }
    }
    return TerritoryResult(blackTerritory, whiteTerritory, dame);
  }

  /// Scores [board] under [rule].
  ///
  /// - Chinese (area): living stones on the board + territory.
  /// - Japanese (territory): territory + prisoners (captures made during
  ///   play, plus stones marked dead during scoring, which count as
  ///   prisoners for the opponent).
  ///
  /// [prisoners] holds captures each color made *during play* (from
  /// `GameState.prisoners`); dead-stone prisoners are computed here.
  static ScoreResult score({
    required Board board,
    required Set<int> deadStones,
    required ScoringRule rule,
    required double komi,
    required Map<Stone, int> prisoners,
  }) {
    final territory = floodFillTerritory(board, deadStones);
    final deadBlack = deadStones
        .where((i) => board.stoneAtIndex(i) == Stone.black)
        .length;
    final deadWhite = deadStones
        .where((i) => board.stoneAtIndex(i) == Stone.white)
        .length;

    double blackScore;
    double whiteScore;
    if (rule == ScoringRule.chinese) {
      final aliveBlack = board.countStones(Stone.black) - deadBlack;
      final aliveWhite = board.countStones(Stone.white) - deadWhite;
      blackScore = (aliveBlack + territory.blackTerritory.length).toDouble();
      whiteScore =
          (aliveWhite + territory.whiteTerritory.length).toDouble() + komi;
    } else {
      final blackPrisoners = (prisoners[Stone.black] ?? 0) + deadWhite;
      final whitePrisoners = (prisoners[Stone.white] ?? 0) + deadBlack;
      blackScore = (territory.blackTerritory.length + blackPrisoners)
          .toDouble();
      whiteScore =
          (territory.whiteTerritory.length + whitePrisoners).toDouble() + komi;
    }

    return ScoreResult(
      blackScore: blackScore,
      whiteScore: whiteScore,
      blackTerritory: territory.blackTerritory,
      whiteTerritory: territory.whiteTerritory,
      dame: territory.dame,
    );
  }
}
