import 'package:gochess/core/board.dart';

/// Parses an ASCII board diagram into a [Board], for readable test fixtures:
///
/// ```dart
/// final board = parseBoard('''
///   . . . .
///   . B W .
///   . B W .
///   . . . .
/// ''');
/// ```
///
/// '.' = empty, 'B' = black, 'W' = white. The diagram must be square (rows
/// == columns per row) since [Board] only supports square boards.
Board parseBoard(String ascii) {
  final rows = ascii
      .split('\n')
      .map((l) => l.trim())
      .where((l) => l.isNotEmpty)
      .toList();
  final size = rows.length;
  var board = Board.empty(size);
  for (var row = 0; row < size; row++) {
    final tokens = rows[row].split(RegExp(r'\s+'));
    if (tokens.length != size) {
      throw FormatException(
        'Row $row has ${tokens.length} tokens, expected $size '
        '(parseBoard requires a square diagram)',
      );
    }
    for (var col = 0; col < size; col++) {
      final color = switch (tokens[col]) {
        '.' => Stone.empty,
        'B' => Stone.black,
        'W' => Stone.white,
        final t => throw FormatException('Unknown token "$t" at ($col,$row)'),
      };
      if (color != Stone.empty) {
        board = board.place(col, row, color);
      }
    }
  }
  return board;
}
