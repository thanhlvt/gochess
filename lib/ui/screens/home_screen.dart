import 'package:flutter/material.dart';
import 'package:gochess/core/board.dart';
import 'package:gochess/core/scoring.dart';
import 'package:gochess/state/game_config.dart';

import 'game_screen.dart';

class HomeScreen extends StatefulWidget {
  const HomeScreen({super.key});

  @override
  State<HomeScreen> createState() => _HomeScreenState();
}

class _HomeScreenState extends State<HomeScreen> {
  int _boardSize = 9;
  ScoringRule _scoringRule = ScoringRule.chinese;
  bool _tableMode = false;
  GameMode _mode = GameMode.pvp;
  Stone _humanColor = Stone.black;

  bool get _isAiMode => _mode != GameMode.pvp;

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text('Cờ Vây')),
      body: Center(
        child: ConstrainedBox(
          constraints: const BoxConstraints(maxWidth: 420),
          child: SingleChildScrollView(
            padding: const EdgeInsets.all(24),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                Text(
                  'Ván mới',
                  style: Theme.of(context).textTheme.headlineSmall,
                ),
                const SizedBox(height: 24),
                Text(
                  'Chế độ chơi',
                  style: Theme.of(context).textTheme.titleMedium,
                ),
                const SizedBox(height: 8),
                SegmentedButton<GameMode>(
                  segments: const [
                    ButtonSegment(
                      value: GameMode.pvp,
                      label: Text('Người vs Người'),
                    ),
                    ButtonSegment(
                      value: GameMode.aiEasy,
                      label: Text('vs Máy: Dễ'),
                    ),
                    ButtonSegment(
                      value: GameMode.aiMedium,
                      label: Text('vs Máy: Trung bình'),
                    ),
                    ButtonSegment(
                      value: GameMode.aiHard,
                      label: Text('vs Máy: Khó'),
                    ),
                  ],
                  selected: {_mode},
                  onSelectionChanged: (s) => setState(() => _mode = s.first),
                ),
                if (_isAiMode) ...[
                  const SizedBox(height: 24),
                  Text(
                    'Quân của bạn',
                    style: Theme.of(context).textTheme.titleMedium,
                  ),
                  const SizedBox(height: 8),
                  SegmentedButton<Stone>(
                    segments: const [
                      ButtonSegment(
                        value: Stone.black,
                        label: Text('Đen (đi trước)'),
                      ),
                      ButtonSegment(value: Stone.white, label: Text('Trắng')),
                    ],
                    selected: {_humanColor},
                    onSelectionChanged: (s) =>
                        setState(() => _humanColor = s.first),
                  ),
                ],
                const SizedBox(height: 24),
                Text('Cỡ bàn', style: Theme.of(context).textTheme.titleMedium),
                const SizedBox(height: 8),
                SegmentedButton<int>(
                  segments: const [
                    ButtonSegment(value: 9, label: Text('9x9')),
                    ButtonSegment(value: 13, label: Text('13x13')),
                    ButtonSegment(value: 19, label: Text('19x19')),
                  ],
                  selected: {_boardSize},
                  onSelectionChanged: (s) =>
                      setState(() => _boardSize = s.first),
                ),
                const SizedBox(height: 24),
                Text(
                  'Luật đếm điểm',
                  style: Theme.of(context).textTheme.titleMedium,
                ),
                const SizedBox(height: 8),
                SegmentedButton<ScoringRule>(
                  segments: const [
                    ButtonSegment(
                      value: ScoringRule.chinese,
                      label: Text('Trung Quốc'),
                    ),
                    ButtonSegment(
                      value: ScoringRule.japanese,
                      label: Text('Nhật Bản'),
                    ),
                  ],
                  selected: {_scoringRule},
                  onSelectionChanged: (s) =>
                      setState(() => _scoringRule = s.first),
                ),
                if (!_isAiMode) ...[
                  const SizedBox(height: 24),
                  SwitchListTile(
                    contentPadding: EdgeInsets.zero,
                    title: const Text('Chế độ ngồi đối diện (table mode)'),
                    value: _tableMode,
                    onChanged: (v) => setState(() => _tableMode = v),
                  ),
                ],
                const SizedBox(height: 24),
                FilledButton(
                  onPressed: _startGame,
                  child: const Padding(
                    padding: EdgeInsets.symmetric(vertical: 12),
                    child: Text('Bắt đầu ván mới'),
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }

  void _startGame() {
    final config = GameConfig(
      boardSize: _boardSize,
      scoringRule: _scoringRule,
      tableMode: _isAiMode ? false : _tableMode,
      mode: _mode,
      humanColor: _humanColor,
    );
    Navigator.of(
      context,
    ).push(MaterialPageRoute(builder: (context) => GameScreen(config: config)));
  }
}
