import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:gochess/data/database.dart';
import 'package:gochess/state/data_providers.dart';

import 'replay_screen.dart';

class HistoryScreen extends ConsumerStatefulWidget {
  const HistoryScreen({super.key});

  @override
  ConsumerState<HistoryScreen> createState() => _HistoryScreenState();
}

class _HistoryScreenState extends ConsumerState<HistoryScreen> {
  late Future<List<GameRow>> _future;

  @override
  void initState() {
    super.initState();
    _future = ref.read(gameRepositoryProvider).history();
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text('Lịch sử ván đấu')),
      body: FutureBuilder<List<GameRow>>(
        future: _future,
        builder: (context, snapshot) {
          if (!snapshot.hasData) {
            return const Center(child: CircularProgressIndicator());
          }
          final games = snapshot.data!;
          if (games.isEmpty) {
            return const Center(child: Text('Chưa có ván nào kết thúc.'));
          }
          return ListView.separated(
            itemCount: games.length,
            separatorBuilder: (_, _) => const Divider(height: 1),
            itemBuilder: (context, i) {
              final g = games[i];
              return ListTile(
                title: Text(
                  '${g.boardSize}x${g.boardSize} - ${_modeLabel(g.gameMode)}',
                ),
                subtitle: Text(
                  '${_formatDate(g.updatedAt)}'
                  '${g.result != null ? ' • ${g.result}' : ''}',
                ),
                trailing: const Icon(Icons.chevron_right),
                onTap: () => Navigator.of(context).push(
                  MaterialPageRoute(
                    builder: (context) => ReplayScreen(
                      sgf: g.movesSgf,
                      title:
                          '${g.boardSize}x${g.boardSize} - ${g.result ?? ''}',
                    ),
                  ),
                ),
              );
            },
          );
        },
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

  String _formatDate(DateTime d) {
    String two(int n) => n.toString().padLeft(2, '0');
    return '${two(d.day)}/${two(d.month)}/${d.year} ${two(d.hour)}:${two(d.minute)}';
  }
}
