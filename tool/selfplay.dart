// Self-play harness used to verify AI strength claims from PLAN.md, e.g.
// "Medium beats Easy >= 80% on 9x9":
//
//   dart run tool/selfplay.dart --a medium --b easy --n 100 --size 9
//
// Flags:
//   --a, --b     easy | medium            (required)
//   --n          number of games          (default 20)
//   --size       board size 9/13/19       (default 9)
//   --time-ms    per-move budget for medium's search (default 500)
import 'dart:io';

import 'package:gochess/ai/ai_player.dart';
import 'package:gochess/ai/easy_ai.dart';
import 'package:gochess/ai/mcts_ai.dart';
import 'package:gochess/core/board.dart';
import 'package:gochess/core/game.dart';
import 'package:gochess/core/rules.dart';

Future<void> main(List<String> args) async {
  final opts = _parseArgs(args);
  final aName = opts['a'] ?? (throw ArgumentError('--a is required'));
  final bName = opts['b'] ?? (throw ArgumentError('--b is required'));
  final n = int.parse(opts['n'] ?? '20');
  final size = int.parse(opts['size'] ?? '9');
  final timeMs = int.parse(opts['time-ms'] ?? '500');
  const komi = 6.5;

  var aWins = 0, bWins = 0, draws = 0;

  for (var i = 0; i < n; i++) {
    final aIsBlack = i.isEven;
    final blackAi = _makeAi(aIsBlack ? aName : bName, komi, timeMs);
    final whiteAi = _makeAi(aIsBlack ? bName : aName, komi, timeMs);

    final game = Game(boardSize: size, komi: komi);
    final maxMoves = size * size * 4;
    var moveCount = 0;

    while (game.current.phase == GamePhase.playing && moveCount < maxMoves) {
      final ai = game.current.toMove == Stone.black ? blackAi : whiteAi;
      final move = await ai.genMove(
        game.current,
        Duration(milliseconds: timeMs),
      );
      if (move.isPass) {
        game.pass();
      } else {
        try {
          game.playMove(move.col!, move.row!);
        } on IllegalMoveException {
          // Defensive: an AI should never propose an illegal move (both
          // Easy and Medium validate against the real position before
          // returning), but don't let a bug in one AI crash the whole
          // batch - just pass instead and keep going.
          game.pass();
        }
      }
      moveCount++;
    }

    final score = game.computeScore();
    final winner = score.winner;
    final label = winner == null
        ? 'draw'
        : (winner == Stone.black) == aIsBlack
        ? 'A wins'
        : 'B wins';
    if (winner == null) {
      draws++;
    } else if ((winner == Stone.black) == aIsBlack) {
      aWins++;
    } else {
      bWins++;
    }
    stdout.writeln(
      'Game ${i + 1}/$n: A=${aIsBlack ? "B(lack)" : "W(hite)"} '
      'B=${aIsBlack ? "W(hite)" : "B(lack)"} '
      '-> ${score.toResultString()} ($label, $moveCount moves)',
    );
  }

  final total = aWins + bWins + draws;
  final aRate = total == 0 ? 0.0 : aWins / total * 100;
  stdout.writeln('');
  stdout.writeln(
    '=== $aName vs $bName on ${size}x$size, $n games ===\n'
    'A ($aName) wins: $aWins\n'
    'B ($bName) wins: $bWins\n'
    'Draws: $draws\n'
    'A win rate: ${aRate.toStringAsFixed(1)}%',
  );
}

AiPlayer _makeAi(String name, double komi, int timeMs) {
  switch (name) {
    case 'easy':
      return EasyAi();
    case 'medium':
      return MctsAi(
        komi: komi,
        timeLimitOverride: (_) => Duration(milliseconds: timeMs),
      );
    default:
      throw ArgumentError('unknown AI "$name" (expected easy|medium)');
  }
}

Map<String, String> _parseArgs(List<String> args) {
  final result = <String, String>{};
  for (var i = 0; i < args.length; i++) {
    final arg = args[i];
    if (arg.startsWith('--') && i + 1 < args.length) {
      result[arg.substring(2)] = args[i + 1];
      i++;
    }
  }
  return result;
}
