import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:gochess/core/board.dart';
import 'package:gochess/core/game.dart';
import 'package:gochess/core/scoring.dart';
import 'package:gochess/state/game_config.dart';
import 'package:gochess/state/game_controller.dart';
import 'package:gochess/state/settings_controller.dart';
import 'package:gochess/state/sound_provider.dart';

import '../board/go_board_widget.dart';

class GameScreen extends ConsumerWidget {
  final GameConfig config;

  const GameScreen({super.key, required this.config});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final view = ref.watch(gameControllerProvider(config));
    final controller = ref.read(gameControllerProvider(config).notifier);

    ref.listen(gameControllerProvider(config), (previous, next) {
      if (previous?.state.phase != GamePhase.finished &&
          next.state.phase == GamePhase.finished) {
        _showResultDialog(context, ref, next, config);
      }
      _maybePlaySound(ref, previous, next);
    });

    return Scaffold(
      appBar: AppBar(title: Text('${config.boardSize}x${config.boardSize} Go')),
      body: SafeArea(
        child: LayoutBuilder(
          builder: (context, constraints) {
            final isWide = constraints.maxWidth > constraints.maxHeight;
            final board = _BoardArea(
              config: config,
              view: view,
              controller: controller,
            );
            final panel = _ControlPanel(
              config: config,
              view: view,
              controller: controller,
            );

            if (isWide) {
              return Row(
                children: [
                  Expanded(flex: 3, child: Center(child: board)),
                  SizedBox(width: 260, child: panel),
                ],
              );
            }
            return Column(
              children: [
                if (config.tableMode)
                  Transform.rotate(
                    angle: 3.14159265,
                    child: _TableModeStrip(view: view),
                  ),
                Expanded(child: Center(child: board)),
                panel,
              ],
            );
          },
        ),
      ),
    );
  }

  void _showResultDialog(
    BuildContext context,
    WidgetRef ref,
    GameViewState view,
    GameConfig config,
  ) {
    final resignedBy = view.state.resignedBy;
    final String resultText;
    if (resignedBy != null) {
      final winner = resignedBy.opponent == Stone.black ? 'Đen' : 'Trắng';
      resultText = '$winner thắng (đối phương đầu hàng)';
    } else {
      final score = ref
          .read(gameControllerProvider(config).notifier)
          .computeScore();
      resultText =
          'Kết quả: ${score.toResultString()}\n'
          'Đen: ${score.blackScore}  -  Trắng: ${score.whiteScore}';
    }
    showDialog<void>(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text('Ván đấu kết thúc'),
        content: Text(resultText),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(context).pop(),
            child: const Text('Đóng'),
          ),
        ],
      ),
    );
  }
}

/// Plays a click/capture sound for a genuinely new move, per flutter-board-ui
/// skill. `previous`/`next` are compared by state identity (a fresh
/// [GameState] object is only ever created when a real move/pass happens -
/// e.g. toggling the "AI is thinking" flag alone does not create one), so
/// this doesn't fire again on unrelated rebuilds.
void _maybePlaySound(
  WidgetRef ref,
  GameViewState? previous,
  GameViewState next,
) {
  if (!ref.read(settingsControllerProvider).soundEnabled) return;
  if (identical(previous?.state, next.state)) return;
  final move = next.state.lastMove;
  if (move == null || !move.isPlay) return;

  final sound = ref.read(soundServiceProvider);
  if (next.state.lastCaptured.isNotEmpty) {
    sound.playCapture();
  } else {
    sound.playClick();
  }
}

class _BoardArea extends ConsumerWidget {
  final GameConfig config;
  final GameViewState view;
  final GameController controller;

  const _BoardArea({
    required this.config,
    required this.view,
    required this.controller,
  });

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final settings = ref.watch(settingsControllerProvider);
    final state = view.state;
    final scoring = state.phase == GamePhase.scoring;
    TerritoryResult? territory;
    if (scoring) {
      territory = Scoring.floodFillTerritory(state.board, state.deadStones);
    }
    final lastMove = state.lastMove;
    final lastMoveIndex =
        (settings.showLastMove && lastMove != null && lastMove.isPlay)
        ? state.board.indexOf(lastMove.col!, lastMove.row!)
        : null;

    return Padding(
      padding: const EdgeInsets.all(12),
      child: GoBoardWidget(
        board: state.board,
        interactive:
            (state.phase == GamePhase.playing || scoring) && !view.isAiThinking,
        showCoordinates: settings.showCoordinates,
        tapMode: settings.tapMode,
        magnifierSetting: settings.magnifier.name,
        lastMoveIndex: lastMoveIndex,
        nextToMove: state.toMove,
        deadStones: state.deadStones,
        blackTerritory: territory?.blackTerritory ?? const {},
        whiteTerritory: territory?.whiteTerritory ?? const {},
        capturedIndices: state.lastCaptured,
        capturedColor: lastMove?.color.opponent,
        onTapDeadGroup: scoring
            ? (col, row) => controller.toggleDeadGroup(col, row)
            : null,
        onConfirmMove: (col, row) {
          final legal = controller.playMove(col, row);
          if (!legal && settings.hapticEnabled) {
            HapticFeedback.lightImpact();
          }
        },
      ),
    );
  }
}

class _ControlPanel extends StatelessWidget {
  final GameConfig config;
  final GameViewState view;
  final GameController controller;

  const _ControlPanel({
    required this.config,
    required this.view,
    required this.controller,
  });

  @override
  Widget build(BuildContext context) {
    final state = view.state;
    Widget content;
    if (state.phase == GamePhase.scoring) {
      content = _ScoringPanel(
        config: config,
        view: view,
        controller: controller,
      );
    } else {
      content = _PlayingPanel(view: view, controller: controller);
    }
    return Container(
      padding: const EdgeInsets.all(12),
      decoration: BoxDecoration(
        border: Border(top: BorderSide(color: Theme.of(context).dividerColor)),
      ),
      // A SingleChildScrollView (rather than a bare Column) means this
      // never overflows even in very short spaces (e.g. a phone in
      // landscape with a 19x19 board taking most of the height) - it just
      // scrolls instead.
      child: SingleChildScrollView(child: content),
    );
  }
}

class _PlayingPanel extends StatelessWidget {
  final GameViewState view;
  final GameController controller;

  const _PlayingPanel({required this.view, required this.controller});

  @override
  Widget build(BuildContext context) {
    final state = view.state;
    final turnLabel = state.toMove == Stone.black ? 'Đen' : 'Trắng';
    return Column(
      mainAxisSize: MainAxisSize.min,
      children: [
        Wrap(
          alignment: WrapAlignment.spaceEvenly,
          spacing: 16,
          runSpacing: 4,
          children: [
            Text(
              'Lượt: $turnLabel',
              style: Theme.of(context).textTheme.titleMedium,
            ),
            Text(
              'Bắt: Đen ${state.prisoners[Stone.black] ?? 0} - '
              'Trắng ${state.prisoners[Stone.white] ?? 0}',
            ),
          ],
        ),
        if (view.isAiThinking) ...[
          const SizedBox(height: 8),
          Row(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              const SizedBox(
                width: 14,
                height: 14,
                child: CircularProgressIndicator(strokeWidth: 2),
              ),
              const SizedBox(width: 8),
              Text(
                'Máy đang nghĩ...',
                style: Theme.of(context).textTheme.bodySmall,
              ),
            ],
          ),
        ],
        const SizedBox(height: 12),
        Wrap(
          spacing: 8,
          runSpacing: 8,
          alignment: WrapAlignment.center,
          children: [
            FilledButton.icon(
              onPressed: state.phase == GamePhase.playing && !view.isAiThinking
                  ? () => controller.pass()
                  : null,
              icon: const Icon(Icons.skip_next),
              label: const Text('Bỏ lượt'),
            ),
            OutlinedButton.icon(
              onPressed: view.canUndo && !view.isAiThinking
                  ? () => controller.undo()
                  : null,
              icon: const Icon(Icons.undo),
              label: const Text('Undo'),
            ),
            OutlinedButton.icon(
              onPressed: view.canRedo && !view.isAiThinking
                  ? () => controller.redo()
                  : null,
              icon: const Icon(Icons.redo),
              label: const Text('Redo'),
            ),
            OutlinedButton.icon(
              onPressed: state.phase != GamePhase.finished && !view.isAiThinking
                  ? () => _confirmResign(context, controller)
                  : null,
              icon: const Icon(Icons.flag),
              label: const Text('Đầu hàng'),
            ),
          ],
        ),
      ],
    );
  }

  void _confirmResign(BuildContext context, GameController controller) {
    showDialog<void>(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text('Xác nhận đầu hàng?'),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(context).pop(),
            child: const Text('Huỷ'),
          ),
          FilledButton(
            onPressed: () {
              controller.resign();
              Navigator.of(context).pop();
            },
            child: const Text('Đầu hàng'),
          ),
        ],
      ),
    );
  }
}

class _ScoringPanel extends StatelessWidget {
  final GameConfig config;
  final GameViewState view;
  final GameController controller;

  const _ScoringPanel({
    required this.config,
    required this.view,
    required this.controller,
  });

  @override
  Widget build(BuildContext context) {
    final score = controller.computeScore();
    return Column(
      mainAxisSize: MainAxisSize.min,
      children: [
        Text(
          'Đang đếm điểm - chạm vào quân để đánh dấu chết/sống',
          textAlign: TextAlign.center,
          style: Theme.of(context).textTheme.bodyMedium,
        ),
        const SizedBox(height: 8),
        Text(
          'Đen: ${score.blackScore}   -   Trắng: ${score.whiteScore}',
          style: Theme.of(context).textTheme.titleMedium,
        ),
        const SizedBox(height: 12),
        Wrap(
          spacing: 8,
          runSpacing: 8,
          alignment: WrapAlignment.center,
          children: [
            OutlinedButton.icon(
              onPressed: () => controller.resumePlaying(),
              icon: const Icon(Icons.play_arrow),
              label: const Text('Chơi tiếp'),
            ),
            FilledButton.icon(
              onPressed: () => controller.finishScoring(),
              icon: const Icon(Icons.check),
              label: const Text('Xác nhận kết quả'),
            ),
          ],
        ),
      ],
    );
  }
}

/// Table-mode strip shown above the board (pre-rotated 180 deg by the
/// caller) so the player sitting across the table can read the turn and
/// prisoner count without picking up the phone.
class _TableModeStrip extends StatelessWidget {
  final GameViewState view;

  const _TableModeStrip({required this.view});

  @override
  Widget build(BuildContext context) {
    final state = view.state;
    final turnLabel = state.toMove == Stone.black ? 'Đen' : 'Trắng';
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 6),
      child: Wrap(
        alignment: WrapAlignment.spaceEvenly,
        spacing: 16,
        children: [
          Text(
            'Lượt: $turnLabel',
            style: Theme.of(context).textTheme.titleSmall,
          ),
          Text(
            'Bắt: Đen ${state.prisoners[Stone.black] ?? 0} - '
            'Trắng ${state.prisoners[Stone.white] ?? 0}',
          ),
        ],
      ),
    );
  }
}
