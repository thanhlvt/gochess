import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:gochess/core/board.dart';
import 'package:gochess/core/scoring.dart';
import 'package:gochess/data/database.dart';
import 'package:gochess/data/game_repo.dart';
import 'package:gochess/state/data_providers.dart';
import 'package:gochess/state/game_config.dart';
import 'package:gochess/state/settings_controller.dart';

import 'game_screen.dart';
import 'history_screen.dart';
import 'settings_screen.dart';

class HomeScreen extends ConsumerStatefulWidget {
  const HomeScreen({super.key});

  @override
  ConsumerState<HomeScreen> createState() => _HomeScreenState();
}

class _HomeScreenState extends ConsumerState<HomeScreen> {
  int? _boardSize;
  ScoringRule? _scoringRule;
  bool? _tableMode;
  GameMode _mode = GameMode.pvp;
  Stone _humanColor = Stone.black;

  Future<GameRow?>? _inProgressFuture;

  bool get _isAiMode => _mode != GameMode.pvp;

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    _refreshInProgress();
  }

  void _refreshInProgress() {
    _inProgressFuture = ref.read(gameRepositoryProvider).latestInProgress();
  }

  @override
  Widget build(BuildContext context) {
    final settings = ref.watch(settingsControllerProvider);
    final boardSize = _boardSize ?? settings.defaultBoardSize;
    final scoringRule = _scoringRule ?? settings.scoringRule;
    final tableMode = _tableMode ?? settings.tableMode;

    return Scaffold(
      appBar: AppBar(
        title: const Text('Cờ Vây'),
        actions: [
          IconButton(
            icon: const Icon(Icons.history),
            tooltip: 'Lịch sử',
            onPressed: () => Navigator.of(context).push(
              MaterialPageRoute(builder: (context) => const HistoryScreen()),
            ),
          ),
          IconButton(
            icon: const Icon(Icons.settings),
            tooltip: 'Cài đặt',
            onPressed: () => Navigator.of(context).push(
              MaterialPageRoute(builder: (context) => const SettingsScreen()),
            ),
          ),
        ],
      ),
      body: Center(
        child: ConstrainedBox(
          constraints: const BoxConstraints(maxWidth: 420),
          child: SingleChildScrollView(
            padding: const EdgeInsets.all(24),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                FutureBuilder<GameRow?>(
                  future: _inProgressFuture,
                  builder: (context, snapshot) {
                    final row = snapshot.data;
                    if (row == null) return const SizedBox.shrink();
                    return Padding(
                      padding: const EdgeInsets.only(bottom: 24),
                      child: Card(
                        child: ListTile(
                          leading: const Icon(Icons.play_circle_outline),
                          title: Text(
                            'Tiếp tục ván ${row.boardSize}x${row.boardSize}',
                          ),
                          subtitle: Text(_modeLabel(row.gameMode)),
                          onTap: () => _resumeGame(row),
                        ),
                      ),
                    );
                  },
                ),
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
                  showSelectedIcon: false,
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
                    showSelectedIcon: false,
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
                  showSelectedIcon: false,
                  segments: const [
                    ButtonSegment(value: 9, label: Text('9x9')),
                    ButtonSegment(value: 13, label: Text('13x13')),
                    ButtonSegment(value: 19, label: Text('19x19')),
                  ],
                  selected: {boardSize},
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
                  showSelectedIcon: false,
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
                  selected: {scoringRule},
                  onSelectionChanged: (s) =>
                      setState(() => _scoringRule = s.first),
                ),
                if (!_isAiMode) ...[
                  const SizedBox(height: 24),
                  SwitchListTile(
                    contentPadding: EdgeInsets.zero,
                    title: const Text('Chế độ ngồi đối diện (table mode)'),
                    value: tableMode,
                    onChanged: (v) => setState(() => _tableMode = v),
                  ),
                ],
                const SizedBox(height: 24),
                FilledButton(
                  onPressed: () =>
                      _startGame(boardSize, scoringRule, tableMode),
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

  String _modeLabel(String mode) {
    switch (mode) {
      case 'pvp':
        return 'Người vs Người';
      case 'aiEasy':
        return 'vs Máy (Dễ)';
      case 'aiMedium':
        return 'vs Máy (Trung bình)';
      case 'aiHard':
        return 'vs Máy (Khó)';
      default:
        return mode;
    }
  }

  Future<void> _resumeGame(GameRow row) async {
    final config = configFromRow(row);
    await Navigator.of(
      context,
    ).push(MaterialPageRoute(builder: (context) => GameScreen(config: config)));
    if (mounted) setState(_refreshInProgress);
  }

  Future<void> _startGame(
    int boardSize,
    ScoringRule scoringRule,
    bool tableMode,
  ) async {
    final existing = await _inProgressFuture;
    if (existing != null && mounted) {
      final proceed = await _confirmAbandon(existing);
      if (proceed != true) return;
      await ref.read(gameRepositoryProvider).abandon(existing.id);
    }
    if (!mounted) return;

    final config = GameConfig(
      boardSize: boardSize,
      scoringRule: scoringRule,
      tableMode: _isAiMode ? false : tableMode,
      mode: _mode,
      humanColor: _humanColor,
    );
    await Navigator.of(
      context,
    ).push(MaterialPageRoute(builder: (context) => GameScreen(config: config)));
    if (mounted) setState(_refreshInProgress);
  }

  Future<bool?> _confirmAbandon(GameRow existing) {
    return showDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text('Có ván đang chơi dở'),
        content: Text(
          'Bạn đang có ván ${existing.boardSize}x${existing.boardSize} chưa xong. '
          'Bắt đầu ván mới sẽ kết thúc ván đó. Tiếp tục?',
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(context).pop(false),
            child: const Text('Huỷ'),
          ),
          FilledButton(
            onPressed: () => Navigator.of(context).pop(true),
            child: const Text('Bắt đầu ván mới'),
          ),
        ],
      ),
    );
  }
}
