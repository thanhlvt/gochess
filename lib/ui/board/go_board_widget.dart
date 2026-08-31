import 'package:flutter/material.dart';
import 'package:gochess/core/board.dart';

import '../theme/board_theme.dart';
import 'board_painter.dart';

enum TapMode { confirm, drag }

/// Renders a [Board] and turns taps into confirmed moves.
///
/// Tap-confirm (default): first tap snaps to the nearest intersection and
/// shows a ghost stone (+ magnifier on larger boards); a second tap on the
/// same intersection confirms it, any other tap moves the ghost instead.
/// This two-step flow (and the magnifier) exists specifically so 19x19 stays
/// usable on small phone screens where a fingertip covers several
/// intersections.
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
  final String? magnifierSetting; // 'auto' | 'on' | 'off'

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
    this.magnifierSetting = 'auto',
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
  Offset? _lastTouchPosition;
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

  bool get _magnifierEnabled {
    switch (widget.magnifierSetting) {
      case 'on':
        return true;
      case 'off':
        return false;
      default: // 'auto'
        return widget.board.size >= 13;
    }
  }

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
      setState(() {
        _ghost = point;
        _lastTouchPosition = details.localPosition;
      });
    }
  }

  void _handleDragStart(DragStartDetails details, Size size) {
    if (widget.tapMode != TapMode.drag || _scoringMode) return;
    final painter = _painterFor(size);
    final point = painter.offsetToPoint(details.localPosition, size);
    setState(() {
      _ghost = point;
      _lastTouchPosition = details.localPosition;
    });
  }

  void _handleDragUpdate(DragUpdateDetails details, Size size) {
    if (widget.tapMode != TapMode.drag || _scoringMode) return;
    final painter = _painterFor(size);
    final point = painter.offsetToPoint(details.localPosition, size);
    setState(() {
      _ghost = point;
      _lastTouchPosition = details.localPosition;
    });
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
        final painter = _painterFor(size);

        if (widget.interactive) {
          final useDrag = widget.tapMode == TapMode.drag && !_scoringMode;
          board = GestureDetector(
            onTapUp: (d) => _handleTapUp(d, size),
            onPanStart: useDrag ? (d) => _handleDragStart(d, size) : null,
            onPanUpdate: useDrag ? (d) => _handleDragUpdate(d, size) : null,
            onPanEnd: useDrag ? _handleDragEnd : null,
            child: board,
          );
        }

        final showMagnifier =
            widget.interactive &&
            !_scoringMode &&
            _ghost != null &&
            _magnifierEnabled;

        return SizedBox(
          width: side,
          height: side,
          child: Stack(
            children: [
              board,
              if (showMagnifier)
                _Magnifier(
                  painter: painter,
                  point: _ghost!,
                  boardSize: size,
                  touchPosition:
                      _lastTouchPosition ?? Offset(side / 2, side / 2),
                ),
            ],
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

/// A magnified, circular preview of the area around the ghost stone,
/// positioned in the board's top corner opposite the touch point so the
/// finger doesn't cover it.
class _Magnifier extends StatelessWidget {
  final BoardPainter painter;
  final GoPoint point;
  final Size boardSize;
  final Offset touchPosition;

  const _Magnifier({
    required this.painter,
    required this.point,
    required this.boardSize,
    required this.touchPosition,
  });

  @override
  Widget build(BuildContext context) {
    final diameter = boardSize.shortestSide * 0.42;
    final onRightHalf = touchPosition.dx > boardSize.width / 2;
    return Positioned(
      top: 8,
      left: onRightHalf ? 8 : null,
      right: onRightHalf ? null : 8,
      child: ClipOval(
        child: Container(
          width: diameter,
          height: diameter,
          decoration: BoxDecoration(
            border: Border.all(color: Colors.black26, width: 2),
            boxShadow: const [BoxShadow(color: Colors.black45, blurRadius: 6)],
          ),
          child: CustomPaint(
            painter: _MagnifiedBoardPainter(
              source: painter,
              focus: point,
              realBoardSize: boardSize,
            ),
          ),
        ),
      ),
    );
  }
}

class _MagnifiedBoardPainter extends CustomPainter {
  final BoardPainter source;
  final GoPoint focus;
  final Size realBoardSize;
  static const _scale = 2.0;

  _MagnifiedBoardPainter({
    required this.source,
    required this.focus,
    required this.realBoardSize,
  });

  @override
  void paint(Canvas canvas, Size size) {
    // Use the same cell size the real board is drawn at, not one derived
    // from this (much smaller) magnifier viewport, or the zoomed content
    // would be geometrically wrong.
    final cell = source.cellSize(realBoardSize);
    final focusCenter = source.pointToOffset(focus.col, focus.row, cell);

    canvas.save();
    canvas.clipRRect(
      RRect.fromRectAndRadius(
        Rect.fromLTWH(0, 0, size.width, size.height),
        Radius.circular(size.width / 2),
      ),
    );
    canvas.translate(size.width / 2, size.height / 2);
    canvas.scale(_scale);
    canvas.translate(-focusCenter.dx, -focusCenter.dy);
    source.paint(canvas, realBoardSize);
    canvas.restore();
  }

  @override
  bool shouldRepaint(covariant _MagnifiedBoardPainter oldDelegate) {
    return oldDelegate.focus != focus ||
        source.shouldRepaint(oldDelegate.source);
  }
}
