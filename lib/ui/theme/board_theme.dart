import 'package:flutter/material.dart';

/// Board-specific colors, kept out of the painter so it never hardcodes
/// theme values directly (per flutter-board-ui skill).
class BoardTheme extends ThemeExtension<BoardTheme> {
  final Color background;
  final Color gridLine;
  final Color starPoint;
  final Color blackStone;
  final Color whiteStone;
  final Color stoneOutline;
  final Color coordinateText;
  final Color lastMoveMarkerOnBlack;
  final Color lastMoveMarkerOnWhite;
  final Color ghostStone;
  final Color blackTerritory;
  final Color whiteTerritory;

  const BoardTheme({
    required this.background,
    required this.gridLine,
    required this.starPoint,
    required this.blackStone,
    required this.whiteStone,
    required this.stoneOutline,
    required this.coordinateText,
    required this.lastMoveMarkerOnBlack,
    required this.lastMoveMarkerOnWhite,
    required this.ghostStone,
    required this.blackTerritory,
    required this.whiteTerritory,
  });

  static const light = BoardTheme(
    background: Color(0xFFDCB35C),
    gridLine: Color(0xFF4A3419),
    starPoint: Color(0xFF4A3419),
    blackStone: Color(0xFF1B1B1B),
    whiteStone: Color(0xFFF7F7F2),
    stoneOutline: Color(0x33000000),
    coordinateText: Color(0xFF4A3419),
    lastMoveMarkerOnBlack: Color(0xFFE0E0E0),
    lastMoveMarkerOnWhite: Color(0xFFD03A3A),
    ghostStone: Color(0x8A555555),
    blackTerritory: Color(0xFF1B1B1B),
    whiteTerritory: Color(0xFFF7F7F2),
  );

  static const dark = BoardTheme(
    background: Color(0xFF3E2E1A),
    gridLine: Color(0xFFCBB58C),
    starPoint: Color(0xFFCBB58C),
    blackStone: Color(0xFF0D0D0D),
    whiteStone: Color(0xFFEDEDED),
    stoneOutline: Color(0x40000000),
    coordinateText: Color(0xFFCBB58C),
    lastMoveMarkerOnBlack: Color(0xFFE0E0E0),
    lastMoveMarkerOnWhite: Color(0xFFFF6E6E),
    ghostStone: Color(0x8ACCCCCC),
    blackTerritory: Color(0xFF0D0D0D),
    whiteTerritory: Color(0xFFEDEDED),
  );

  @override
  BoardTheme copyWith({
    Color? background,
    Color? gridLine,
    Color? starPoint,
    Color? blackStone,
    Color? whiteStone,
    Color? stoneOutline,
    Color? coordinateText,
    Color? lastMoveMarkerOnBlack,
    Color? lastMoveMarkerOnWhite,
    Color? ghostStone,
    Color? blackTerritory,
    Color? whiteTerritory,
  }) {
    return BoardTheme(
      background: background ?? this.background,
      gridLine: gridLine ?? this.gridLine,
      starPoint: starPoint ?? this.starPoint,
      blackStone: blackStone ?? this.blackStone,
      whiteStone: whiteStone ?? this.whiteStone,
      stoneOutline: stoneOutline ?? this.stoneOutline,
      coordinateText: coordinateText ?? this.coordinateText,
      lastMoveMarkerOnBlack:
          lastMoveMarkerOnBlack ?? this.lastMoveMarkerOnBlack,
      lastMoveMarkerOnWhite:
          lastMoveMarkerOnWhite ?? this.lastMoveMarkerOnWhite,
      ghostStone: ghostStone ?? this.ghostStone,
      blackTerritory: blackTerritory ?? this.blackTerritory,
      whiteTerritory: whiteTerritory ?? this.whiteTerritory,
    );
  }

  @override
  BoardTheme lerp(ThemeExtension<BoardTheme>? other, double t) {
    if (other is! BoardTheme) return this;
    return BoardTheme(
      background: Color.lerp(background, other.background, t)!,
      gridLine: Color.lerp(gridLine, other.gridLine, t)!,
      starPoint: Color.lerp(starPoint, other.starPoint, t)!,
      blackStone: Color.lerp(blackStone, other.blackStone, t)!,
      whiteStone: Color.lerp(whiteStone, other.whiteStone, t)!,
      stoneOutline: Color.lerp(stoneOutline, other.stoneOutline, t)!,
      coordinateText: Color.lerp(coordinateText, other.coordinateText, t)!,
      lastMoveMarkerOnBlack: Color.lerp(
        lastMoveMarkerOnBlack,
        other.lastMoveMarkerOnBlack,
        t,
      )!,
      lastMoveMarkerOnWhite: Color.lerp(
        lastMoveMarkerOnWhite,
        other.lastMoveMarkerOnWhite,
        t,
      )!,
      ghostStone: Color.lerp(ghostStone, other.ghostStone, t)!,
      blackTerritory: Color.lerp(blackTerritory, other.blackTerritory, t)!,
      whiteTerritory: Color.lerp(whiteTerritory, other.whiteTerritory, t)!,
    );
  }
}
