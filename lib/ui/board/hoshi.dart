import 'package:gochess/core/board.dart';

/// Standard star-point (hoshi) markers shown on the board for each size.
/// Purely cosmetic - not related to handicap placement.
List<GoPoint> hoshiPoints(int boardSize) {
  switch (boardSize) {
    case 19:
      const pts = [3, 9, 15];
      return [
        for (final c in pts)
          for (final r in pts) GoPoint(c, r),
      ];
    case 13:
      const corners = [3, 9];
      return [
        for (final c in corners)
          for (final r in corners) GoPoint(c, r),
        const GoPoint(6, 6),
      ];
    case 9:
      const corners = [2, 6];
      return [
        for (final c in corners)
          for (final r in corners) GoPoint(c, r),
        const GoPoint(4, 4),
      ];
    default:
      return const [];
  }
}
