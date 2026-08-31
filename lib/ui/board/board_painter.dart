import 'dart:math' as math;
import 'dart:ui' as ui;

import 'package:flutter/material.dart';
import 'package:gochess/core/board.dart';

import '../theme/board_theme.dart';
import 'hoshi.dart';

const _columnLabels = 'ABCDEFGHJKLMNOPQRST'; // skips 'I' for on-screen coords

String columnLabel(int col) => _columnLabels[col];

/// Paints the board: background -> grid -> star points -> coordinates ->
/// stones -> last-move marker -> dead-stone/territory overlay -> ghost
/// stone. Layout: the board is always square, `cell = size / (n + 1)`
/// (leaving half a cell of margin all around), and intersection (col, row)
/// maps to pixel ((col+1)*cell, (row+1)*cell).
class BoardPainter extends CustomPainter {
  final Board board;
  final BoardTheme theme;
  final bool showCoordinates;
  final int? lastMoveIndex;
  final Set<int> deadStones;
  final Set<int> blackTerritory;
  final Set<int> whiteTerritory;
  final GoPoint? ghostPoint;
  final Stone? ghostColor;

  BoardPainter({
    required this.board,
    required this.theme,
    required this.showCoordinates,
    this.lastMoveIndex,
    this.deadStones = const {},
    this.blackTerritory = const {},
    this.whiteTerritory = const {},
    this.ghostPoint,
    this.ghostColor,
  });

  double cellSize(Size size) => size.width / (board.size + 1);

  Offset pointToOffset(int col, int row, double cell) =>
      Offset((col + 1) * cell, (row + 1) * cell);

  /// Inverse of [pointToOffset]: snaps a raw touch position to the nearest
  /// intersection, or returns null if it's too far from any (outside the
  /// `0.5 * cell` hit radius).
  GoPoint? offsetToPoint(Offset position, Size size) {
    final cell = cellSize(size);
    final col = (position.dx / cell - 1).round();
    final row = (position.dy / cell - 1).round();
    if (col < 0 || col >= board.size || row < 0 || row >= board.size) {
      return null;
    }
    final center = pointToOffset(col, row, cell);
    if ((position - center).distance > cell * 0.5) return null;
    return GoPoint(col, row);
  }

  @override
  void paint(Canvas canvas, Size size) {
    final cell = cellSize(size);
    _paintBackground(canvas, size);
    _paintGrid(canvas, cell);
    _paintStarPoints(canvas, cell);
    if (showCoordinates) _paintCoordinates(canvas, size, cell);
    _paintStones(canvas, cell);
    _paintLastMoveMarker(canvas, cell);
    _paintScoringOverlay(canvas, cell);
    _paintGhost(canvas, cell);
  }

  void _paintBackground(Canvas canvas, Size size) {
    canvas.drawRect(
      Rect.fromLTWH(0, 0, size.width, size.height),
      Paint()..color = theme.background,
    );
  }

  void _paintGrid(Canvas canvas, double cell) {
    final paint = Paint()
      ..color = theme.gridLine
      ..strokeWidth = math.max(1, cell * 0.04);
    final n = board.size;
    final start = pointToOffset(0, 0, cell);
    final end = pointToOffset(n - 1, n - 1, cell);
    for (var i = 0; i < n; i++) {
      final x = start.dx + i * cell;
      canvas.drawLine(Offset(x, start.dy), Offset(x, end.dy), paint);
      final y = start.dy + i * cell;
      canvas.drawLine(Offset(start.dx, y), Offset(end.dx, y), paint);
    }
  }

  void _paintStarPoints(Canvas canvas, double cell) {
    final paint = Paint()..color = theme.starPoint;
    for (final p in hoshiPoints(board.size)) {
      canvas.drawCircle(pointToOffset(p.col, p.row, cell), cell * 0.09, paint);
    }
  }

  void _paintCoordinates(Canvas canvas, Size size, double cell) {
    final style = TextStyle(
      color: theme.coordinateText,
      fontSize: cell * 0.32,
      fontWeight: FontWeight.w500,
    );
    for (var col = 0; col < board.size; col++) {
      _drawText(
        canvas,
        columnLabel(col),
        Offset((col + 1) * cell, cell * 0.5),
        style,
      );
      _drawText(
        canvas,
        columnLabel(col),
        Offset((col + 1) * cell, size.height - cell * 0.5),
        style,
      );
    }
    for (var row = 0; row < board.size; row++) {
      final label = '${board.size - row}';
      _drawText(canvas, label, Offset(cell * 0.5, (row + 1) * cell), style);
      _drawText(
        canvas,
        label,
        Offset(size.width - cell * 0.5, (row + 1) * cell),
        style,
      );
    }
  }

  void _drawText(Canvas canvas, String text, Offset center, TextStyle style) {
    final painter = TextPainter(
      text: TextSpan(text: text, style: style),
      textDirection: TextDirection.ltr,
    )..layout();
    painter.paint(
      canvas,
      center - Offset(painter.width / 2, painter.height / 2),
    );
  }

  void _paintStones(Canvas canvas, double cell) {
    for (var i = 0; i < board.pointCount; i++) {
      final stone = board.stoneAtIndex(i);
      if (stone == Stone.empty) continue;
      final p = board.pointOf(i);
      final center = pointToOffset(p.col, p.row, cell);
      final isDead = deadStones.contains(i);
      _drawStone(canvas, center, cell, stone, opacity: isDead ? 0.4 : 1.0);
    }
  }

  void _drawStone(
    Canvas canvas,
    Offset center,
    double cell,
    Stone stone, {
    double opacity = 1.0,
  }) {
    final radius = cell * 0.47;
    final base = stone == Stone.black ? theme.blackStone : theme.whiteStone;
    final highlight = stone == Stone.black
        ? Colors.white.withValues(alpha: 0.25)
        : Colors.white.withValues(alpha: 0.9);
    final shader = ui.Gradient.radial(
      center - Offset(radius * 0.3, radius * 0.3),
      radius * 1.4,
      [highlight, base],
      [0.0, 1.0],
    );

    final needsLayer = opacity < 1.0;
    if (needsLayer) {
      canvas.saveLayer(
        Rect.fromCircle(center: center, radius: radius * 1.1),
        Paint()..color = Colors.white.withValues(alpha: opacity),
      );
    }
    canvas.drawCircle(center, radius, Paint()..shader = shader);
    canvas.drawCircle(
      center,
      radius,
      Paint()
        ..color = theme.stoneOutline
        ..style = PaintingStyle.stroke
        ..strokeWidth = math.max(1, cell * 0.02),
    );
    if (needsLayer) canvas.restore();
  }

  void _paintLastMoveMarker(Canvas canvas, double cell) {
    final idx = lastMoveIndex;
    if (idx == null) return;
    final stone = board.stoneAtIndex(idx);
    if (stone == Stone.empty) return;
    final p = board.pointOf(idx);
    final center = pointToOffset(p.col, p.row, cell);
    final color = stone == Stone.black
        ? theme.lastMoveMarkerOnBlack
        : theme.lastMoveMarkerOnWhite;
    canvas.drawCircle(
      center,
      cell * 0.16,
      Paint()
        ..color = color
        ..style = PaintingStyle.stroke
        ..strokeWidth = math.max(1.5, cell * 0.05),
    );
  }

  void _paintScoringOverlay(Canvas canvas, double cell) {
    void paintDots(Set<int> indices, Color color) {
      final paint = Paint()..color = color.withValues(alpha: 0.55);
      for (final i in indices) {
        final p = board.pointOf(i);
        final center = pointToOffset(p.col, p.row, cell);
        final side = cell * 0.22;
        canvas.drawRect(
          Rect.fromCenter(center: center, width: side, height: side),
          paint,
        );
      }
    }

    paintDots(blackTerritory, theme.blackTerritory);
    paintDots(whiteTerritory, theme.whiteTerritory);
  }

  void _paintGhost(Canvas canvas, double cell) {
    final point = ghostPoint;
    final color = ghostColor;
    if (point == null || color == null) return;
    _drawStone(
      canvas,
      pointToOffset(point.col, point.row, cell),
      cell,
      color,
      opacity: 0.5,
    );
  }

  @override
  bool shouldRepaint(covariant BoardPainter oldDelegate) {
    return !identical(oldDelegate.board, board) ||
        oldDelegate.theme != theme ||
        oldDelegate.showCoordinates != showCoordinates ||
        oldDelegate.lastMoveIndex != lastMoveIndex ||
        oldDelegate.ghostPoint != ghostPoint ||
        oldDelegate.ghostColor != ghostColor ||
        !_setEquals(oldDelegate.deadStones, deadStones) ||
        !_setEquals(oldDelegate.blackTerritory, blackTerritory) ||
        !_setEquals(oldDelegate.whiteTerritory, whiteTerritory);
  }

  static bool _setEquals(Set<int> a, Set<int> b) =>
      a.length == b.length && a.containsAll(b);
}
