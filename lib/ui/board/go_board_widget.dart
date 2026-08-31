import 'package:flutter/material.dart';
import 'package:gochess/core/board.dart';

import '../theme/board_theme.dart';
import 'board_painter.dart';

enum TapMode { confirm, drag }

/// Renders a [Board] and turns taps into confirmed moves.
///
/// Tap-confirm (default): first tap snaps to the nearest intersection and
/// shows a ghost stone; a second tap on the same intersection confirms it,
/// any other tap moves the ghost instead. The board itself is wrapped in an
/// [InteractiveViewer] so the user can pinch-zoom and pan - this (rather than
/// an automatic magnifier popup) is what keeps 19x19 usable on small phone
/// screens where a fingertip covers several intersections.
class GoBoardWidget extends StatefulWidget {
  final Board board;
  final bool showCoordinates;
  final bool interactive;
  final int? lastMoveIndex;
  final Set<int> deadStones;
  final Set<int> blackTerritory;
  final Set<int> whiteTerritory;
  final Stone nextToMove;
  final TapMode tapMode;

  /// Points just captured by the move that produced [lastMoveIndex] (see
  /// `GameState.lastCaptured`) and the color they were - drawn fading out
  /// rather than just disappearing. See board_painter.dart.
  final Set<int> capturedIndices;
  final Stone? capturedColor;

  final void Function(int col, int row) onConfirmMove;
  final void Function(int col, int row)? onTapDeadGroup;

  const GoBoardWidget({
    super.key,
    required this.board,
    required this.onConfirmMove,
    this.showCoordinates = true,
    this.interactive = true,
    this.lastMoveIndex,
    this.deadStones = const {},
    this.blackTerritory = const {},
    this.whiteTerritory = const {},
    this.nextToMove = Stone.black,
    this.tapMode = TapMode.confirm,
    this.capturedIndices = const {},
    this.capturedColor,
    this.onTapDeadGroup,
  });

  @override
  State<GoBoardWidget> createState() => _GoBoardWidgetState();
}

class _GoBoardWidgetState extends State<GoBoardWidget>
    with SingleTickerProviderStateMixin {
  GoPoint? _ghost;
  late final AnimationController _moveAnimation;

  @override
  void initState() {
    super.initState();
    // Covers both the 120ms placement scale-in and the 150ms capture
    // fade-out (see board_painter.dart); starts finished so a freshly
    // built board (e.g. opening a replay) doesn't animate in.
    _moveAnimation = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 150),
    )..value = 1.0;
  }

  @override
  void dispose() {
    _moveAnimation.dispose();
    super.dispose();
  }

  bool get _scoringMode => widget.onTapDeadGroup != null;

  void _reset() => setState(() => _ghost = null);

  void _handleTapUp(TapUpDetails details, Size size) {
    final painter = _painterFor(size);
    final point = painter.offsetToPoint(details.localPosition, size);
    if (point == null) return;

    if (_scoringMode) {
      widget.onTapDeadGroup?.call(point.col, point.row);
      return;
    }

    if (widget.tapMode == TapMode.drag) {
      // Drag mode places directly; tap-up here is only reached for a plain
      // tap (no drag), treated the same as a direct placement attempt.
      widget.onConfirmMove(point.col, point.row);
      return;
    }

    if (_ghost == point) {
      widget.onConfirmMove(point.col, point.row);
      setState(() => _ghost = null);
    } else {
      setState(() => _ghost = point);
    }
  }

  void _handleDragStart(DragStartDetails details, Size size) {
    if (widget.tapMode != TapMode.drag || _scoringMode) return;
    final painter = _painterFor(size);
    final point = painter.offsetToPoint(details.localPosition, size);
    setState(() => _ghost = point);
  }

  void _handleDragUpdate(DragUpdateDetails details, Size size) {
    if (widget.tapMode != TapMode.drag || _scoringMode) return;
    final painter = _painterFor(size);
    final point = painter.offsetToPoint(details.localPosition, size);
    setState(() => _ghost = point);
  }

  void _handleDragEnd(DragEndDetails details) {
    if (widget.tapMode != TapMode.drag || _scoringMode) return;
    final point = _ghost;
    setState(() => _ghost = null);
    if (point != null) widget.onConfirmMove(point.col, point.row);
  }

  BoardPainter _painterFor(Size size) {
    final theme = Theme.of(context).extension<BoardTheme>() ?? BoardTheme.light;
    return BoardPainter(
      board: widget.board,
      theme: theme,
      showCoordinates: widget.showCoordinates,
      lastMoveIndex: widget.lastMoveIndex,
      deadStones: widget.deadStones,
      blackTerritory: widget.blackTerritory,
      whiteTerritory: widget.whiteTerritory,
      ghostPoint: _ghost,
      ghostColor: _scoringMode ? null : widget.nextToMove,
      capturedIndices: widget.capturedIndices,
      capturedColor: widget.capturedColor,
      animationProgress: _moveAnimation.value,
    );
  }

  @override
  Widget build(BuildContext context) {
    return LayoutBuilder(
      builder: (context, constraints) {
        final side = constraints.biggest.shortestSide;
        final size = Size(side, side);

        Widget board = AnimatedBuilder(
          animation: _moveAnimation,
          builder: (context, _) =>
              CustomPaint(size: size, painter: _painterFor(size)),
        );

        final useDrag = widget.tapMode == TapMode.drag && !_scoringMode;
        if (widget.interactive) {
          board = GestureDetector(
            onTapUp: (d) => _handleTapUp(d, size),
            onPanStart: useDrag ? (d) => _handleDragStart(d, size) : null,
            onPanUpdate: useDrag ? (d) => _handleDragUpdate(d, size) : null,
            onPanEnd: useDrag ? _handleDragEnd : null,
            child: board,
          );
        }

        return SizedBox(
          width: side,
          height: side,
          // Pinch-to-zoom + pan replaces the old magnifier popup as the way
          // to place stones precisely on 19x19. Panning is disabled in drag
          // mode so a single-finger drag always moves the ghost stone rather
          // than racing InteractiveViewer's own pan gesture for the pointer;
          // pinch-scale still works there since it needs a second finger.
          child: InteractiveViewer(
            minScale: 1.0,
            maxScale: 4.0,
            panEnabled: !useDrag,
            child: board,
          ),
        );
      },
    );
  }

  @override
  void didUpdateWidget(covariant GoBoardWidget oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (!identical(oldWidget.board, widget.board)) {
      // A move was confirmed elsewhere (or state reset) -> drop any ghost.
      _reset();
      if (widget.lastMoveIndex != null || widget.capturedIndices.isNotEmpty) {
        _moveAnimation.forward(from: 0);
      }
    }
  }
}
