import 'board.dart';

/// Standard handicap star-point layout, looked up per board size rather than
/// derived, per the traditional Japanese handicap-point convention:
///
///   2: two opposite corners (hi,lo) (lo,hi)
///   3: + (hi,hi)
///   4: + (lo,lo)                      -> all four corners
///   5: 4 corners + center
///   6: 4 corners + (lo,mid) (hi,mid)  -> left/right sides
///   7: 6 + center
///   8: 4 corners + left/right + (mid,lo) (mid,hi) -> top/bottom sides too
///   9: 8 + center
///
/// Only 2-9 stones are supported (0/1 place no extra stones: a 1-stone
/// "handicap" is just Black playing first as usual, with no board setup).
List<GoPoint> handicapStonePositions(int boardSize, int count) {
  if (count < 2) return const [];
  final n = count > 9 ? 9 : count;

  final int lo, mid, hi;
  switch (boardSize) {
    case 9:
      lo = 2;
      mid = 4;
      hi = 6;
    case 13:
      lo = 3;
      mid = 6;
      hi = 9;
    case 19:
      lo = 3;
      mid = 9;
      hi = 15;
    default:
      throw ArgumentError('Unsupported board size for handicap: $boardSize');
  }

  final corners = [
    GoPoint(hi, lo),
    GoPoint(lo, hi),
    GoPoint(hi, hi),
    GoPoint(lo, lo),
  ];
  final sides = [GoPoint(lo, mid), GoPoint(hi, mid)];
  final topBottom = [GoPoint(mid, lo), GoPoint(mid, hi)];
  final center = GoPoint(mid, mid);

  final points = <GoPoint>[];
  if (n >= 2) points.addAll(corners.take(2));
  if (n >= 3) points.add(corners[2]);
  if (n >= 4) points.add(corners[3]);
  if (n == 5) {
    points.add(center);
    return points;
  }
  if (n >= 6) points.addAll(sides);
  if (n == 7) {
    points.add(center);
    return points;
  }
  if (n >= 8) points.addAll(topBottom);
  if (n == 9) points.add(center);
  return points;
}
