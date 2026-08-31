import 'board.dart';
import 'game.dart';
import 'scoring.dart';

/// SGF is the app's persistence format for a game's move list: saving means
/// serializing to SGF, loading means replaying an SGF through [Game] via
/// [gameFromSgf]. This keeps saved data forever in sync with the rules
/// engine (see local-persistence skill).
///
/// Coordinates use SGF's own convention: consecutive letters a-s for 0-18,
/// *including* 'i' (SGF does not skip it - only on-screen board coordinates
/// skip the letter I).
class SgfNode {
  final Map<String, List<String>> props = {};
}

String _coord(int i) => String.fromCharCode('a'.codeUnitAt(0) + i);

String _formatNumber(double v) =>
    v == v.roundToDouble() ? v.toStringAsFixed(0) : v.toString();

/// Serializes the moves actually played so far (up to the current undo/redo
/// pointer) into an SGF game-tree string. Branches created and abandoned via
/// undo+new-move are not included, since they were never "played".
String gameToSgf(Game game, {String? result}) {
  final buffer = StringBuffer();
  buffer.write('(;GM[1]FF[4]CA[UTF-8]');
  buffer.write('SZ[${game.boardSize}]');
  buffer.write('KM[${_formatNumber(game.komi)}]');
  if (game.handicap >= 2) buffer.write('HA[${game.handicap}]');
  buffer.write(
    'RU[${game.scoringRule == ScoringRule.chinese ? 'Chinese' : 'Japanese'}]',
  );

  final effectiveResult = result ?? computeAutoResult(game);
  if (effectiveResult != null) buffer.write('RE[$effectiveResult]');

  if (game.handicapStones.isNotEmpty) {
    buffer.write('AB');
    for (final p in game.handicapStones) {
      buffer.write('[${_coord(p.col)}${_coord(p.row)}]');
    }
  }

  for (final state in game.history) {
    final move = state.lastMove;
    if (move == null || move.isResign) continue;
    final tag = move.color == Stone.black ? 'B' : 'W';
    if (move.isPass) {
      buffer.write(';$tag[]');
    } else {
      buffer.write(';$tag[${_coord(move.col!)}${_coord(move.row!)}]');
    }
  }
  buffer.write(')');
  return buffer.toString();
}

/// The SGF `RE` value implied by [game]'s current state: null if not yet
/// finished, `"B+R"`/`"W+R"` for a resignation, else the computed score
/// (e.g. `"B+3.5"`). Also used directly by callers that need a result
/// string without round-tripping through SGF (e.g. to store in the games
/// database alongside the SGF text).
String? computeAutoResult(Game game) {
  final state = game.current;
  if (state.phase != GamePhase.finished) return null;
  if (state.resignedBy != null) {
    final winner = state.resignedBy!.opponent;
    return '${winner == Stone.black ? 'B' : 'W'}+R';
  }
  return game.computeScore().toResultString();
}

/// Parses a minimal, self-consistent subset of SGF: a single game tree with
/// no variations, produced by [gameToSgf] (and compatible with SGF written
/// by most other editors for a plain move sequence). Root node game-info
/// properties are read (SZ, KM, HA, RU); handicap stones are recreated via
/// the same standard table used by [Game] (this app never writes a
/// non-standard AB list), then moves are replayed through the rules engine.
Game gameFromSgf(String sgf) {
  final nodes = _parseNodes(sgf);
  if (nodes.isEmpty) {
    throw const FormatException('empty or invalid SGF');
  }
  final root = nodes.first;
  final size = int.parse(root.props['SZ']?.first ?? '19');
  final komi = double.parse(root.props['KM']?.first ?? '6.5');
  final handicap = int.tryParse(root.props['HA']?.first ?? '0') ?? 0;
  final ruValue = (root.props['RU']?.first ?? 'Chinese').toLowerCase();
  final rule = ruValue.contains('japan')
      ? ScoringRule.japanese
      : ScoringRule.chinese;

  final game = Game(
    boardSize: size,
    komi: komi,
    handicap: handicap,
    scoringRule: rule,
  );

  for (final node in nodes.skip(1)) {
    final String tag;
    if (node.props.containsKey('B')) {
      tag = 'B';
    } else if (node.props.containsKey('W')) {
      tag = 'W';
    } else {
      continue;
    }
    if (game.current.phase != GamePhase.playing) continue;
    final value = node.props[tag]!.first;
    if (value.isEmpty) {
      game.pass();
    } else {
      final col = value.codeUnitAt(0) - 'a'.codeUnitAt(0);
      final row = value.codeUnitAt(1) - 'a'.codeUnitAt(0);
      game.playMove(col, row);
    }
  }
  return game;
}

List<SgfNode> _parseNodes(String sgf) {
  final trimmed = sgf.trim();
  var body = trimmed;
  if (body.startsWith('(')) body = body.substring(1);
  if (body.endsWith(')')) body = body.substring(0, body.length - 1);

  final nodes = <SgfNode>[];
  var i = 0;
  final n = body.length;
  while (i < n) {
    if (body[i] != ';') {
      i++;
      continue;
    }
    i++; // skip ';'
    final node = SgfNode();
    while (i < n) {
      while (i < n && body[i].trim().isEmpty) {
        i++;
      }
      if (i >= n || !RegExp(r'[A-Z]').hasMatch(body[i])) break;
      final keyStart = i;
      while (i < n && RegExp(r'[A-Z]').hasMatch(body[i])) {
        i++;
      }
      final key = body.substring(keyStart, i);
      final values = <String>[];
      while (i < n && body[i] == '[') {
        final valueStart = i + 1;
        final valueEnd = body.indexOf(']', valueStart);
        values.add(body.substring(valueStart, valueEnd));
        i = valueEnd + 1;
      }
      node.props[key] = values;
    }
    nodes.add(node);
  }
  return nodes;
}
