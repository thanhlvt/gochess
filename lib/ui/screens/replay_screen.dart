import 'package:flutter/material.dart';
import 'package:gochess/core/game.dart';
import 'package:gochess/core/sgf.dart';
import 'package:gochess/data/sgf_export.dart';

import '../board/go_board_widget.dart';

/// Read-only playback of a finished (or in-progress) game loaded from SGF,
/// stepping through `history` via a slider/buttons - the core engine's own
/// undo/redo pointer is reused for this, no separate replay state needed.
class ReplayScreen extends StatefulWidget {
  final String sgf;
  final String title;

  const ReplayScreen({super.key, required this.sgf, required this.title});

  @override
  State<ReplayScreen> createState() => _ReplayScreenState();
}

class _ReplayScreenState extends State<ReplayScreen> {
  late final Game _game;
  late int _index;
  late final int _lastIndex;

  @override
  void initState() {
    super.initState();
    _game = gameFromSgf(widget.sgf);
    _lastIndex = _game.history.length - 1;
    _index = _lastIndex;
    // gameFromSgf() plays every move, leaving the pointer at the end;
    // step back to the start for browsing from move 0.
    while (_game.canUndo) {
      _game.undo();
    }
  }

  void _goTo(int index) {
    setState(() {
      _index = index.clamp(0, _lastIndex);
      while (_game.history.length - 1 < _index && _game.canRedo) {
        _game.redo();
      }
      while (_game.history.length - 1 > _index && _game.canUndo) {
        _game.undo();
      }
    });
  }

  @override
  Widget build(BuildContext context) {
    final state = _game.current;
    final lastMove = state.lastMove;
    final lastMoveIndex = (lastMove != null && lastMove.isPlay)
        ? state.board.indexOf(lastMove.col!, lastMove.row!)
        : null;

    return Scaffold(
      appBar: AppBar(
        title: Text(widget.title),
        actions: [
          IconButton(
            icon: const Icon(Icons.ios_share),
            tooltip: 'Chia sẻ SGF',
            onPressed: () =>
                exportSgf(sgf: widget.sgf, boardSize: _game.boardSize),
          ),
        ],
      ),
      body: SafeArea(
        child: Column(
          children: [
            Expanded(
              child: Center(
                child: Padding(
                  padding: const EdgeInsets.all(12),
                  child: GoBoardWidget(
                    board: state.board,
                    interactive: false,
                    lastMoveIndex: lastMoveIndex,
                    nextToMove: state.toMove,
                    onConfirmMove: (_, _) {},
                  ),
                ),
              ),
            ),
            Padding(
              padding: const EdgeInsets.symmetric(horizontal: 16),
              child: Slider(
                value: _index.toDouble(),
                min: 0,
                max: _lastIndex.toDouble().clamp(0, double.infinity),
                divisions: _lastIndex > 0 ? _lastIndex : null,
                label: 'Nước $_index',
                onChanged: (v) => _goTo(v.round()),
              ),
            ),
            Padding(
              padding: const EdgeInsets.only(bottom: 16),
              child: Row(
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  IconButton(
                    icon: const Icon(Icons.skip_previous),
                    onPressed: () => _goTo(0),
                  ),
                  IconButton(
                    icon: const Icon(Icons.chevron_left),
                    onPressed: _game.canUndo ? () => _goTo(_index - 1) : null,
                  ),
                  Text('$_index / $_lastIndex'),
                  IconButton(
                    icon: const Icon(Icons.chevron_right),
                    onPressed: _game.canRedo ? () => _goTo(_index + 1) : null,
                  ),
                  IconButton(
                    icon: const Icon(Icons.skip_next),
                    onPressed: () => _goTo(_lastIndex),
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }
}
