import 'board.dart';
import 'handicap.dart';
import 'rules.dart';
import 'scoring.dart';

enum GamePhase { playing, scoring, finished }

class GoMove {
  final Stone color;
  final int? col;
  final int? row;
  final bool isPass;
  final bool isResign;

  // col/row are non-nullable here but nullable fields (pass/resign carry no
  // coordinates), so a plain initializing formal can't enforce that.
  const GoMove.play(this.color, int col, int row)
    // ignore: prefer_initializing_formals
    : col = col,
      // ignore: prefer_initializing_formals
      row = row,
      isPass = false,
      isResign = false;

  const GoMove.pass(this.color)
    : col = null,
      row = null,
      isPass = true,
      isResign = false;

  const GoMove.resign(this.color)
    : col = null,
      row = null,
      isPass = false,
      isResign = true;

  bool get isPlay => !isPass && !isResign;

  @override
  String toString() {
    final c = color == Stone.black ? 'B' : 'W';
    if (isResign) return '$c resigns';
    if (isPass) return '$c pass';
    return '$c ($col,$row)';
  }
}

/// One immutable snapshot of a game in progress. A `Game` keeps a list of
/// these (one per ply actually played) plus a pointer for undo/redo.
class GameState {
  final Board board;
  final Stone toMove;
  final GoMove? lastMove;
  final Set<int> lastCaptured;
  final int consecutivePasses;
  final GamePhase phase;
  final Map<Stone, int> prisoners;
  final Set<int> deadStones;
  final Stone? resignedBy;

  /// Zobrist hashes of every position reached so far along this line of
  /// play (including this one) - used for positional superko.
  final Set<int> positionHashes;

  const GameState({
    required this.board,
    required this.toMove,
    required this.lastMove,
    required this.lastCaptured,
    required this.consecutivePasses,
    required this.phase,
    required this.prisoners,
    required this.deadStones,
    required this.resignedBy,
    required this.positionHashes,
  });
}

/// Mutable controller around an immutable history of [GameState]s.
/// Undo/redo simply moves a pointer through that history; nothing is ever
/// recomputed from scratch.
class Game {
  final int boardSize;
  final double komi;
  final int handicap;
  final ScoringRule scoringRule;
  final List<GoPoint> handicapStones;

  final List<GameState> _states = [];
  int _pointer = 0;

  Game({
    required this.boardSize,
    double? komi,
    this.handicap = 0,
    this.scoringRule = ScoringRule.chinese,
  }) : komi = komi ?? (handicap >= 2 ? 0.5 : 6.5),
       handicapStones = handicapStonePositions(boardSize, handicap) {
    var board = Board.empty(boardSize);
    for (final p in handicapStones) {
      board = board.place(p.col, p.row, Stone.black);
    }
    final initialToMove = handicapStones.isNotEmpty ? Stone.white : Stone.black;
    _states.add(
      GameState(
        board: board,
        toMove: initialToMove,
        lastMove: null,
        lastCaptured: const {},
        consecutivePasses: 0,
        phase: GamePhase.playing,
        prisoners: const {Stone.black: 0, Stone.white: 0},
        deadStones: const {},
        resignedBy: null,
        positionHashes: {board.zobristHash},
      ),
    );
  }

  GameState get current => _states[_pointer];

  bool get canUndo => _pointer > 0;

  bool get canRedo => _pointer < _states.length - 1;

  /// Played states from the start of the game up to (and including) the
  /// current pointer. Does not include states beyond the pointer that were
  /// undone (those are dropped as soon as a new move is played).
  List<GameState> get history =>
      List.unmodifiable(_states.sublist(0, _pointer + 1));

  void _pushState(GameState state) {
    _states.removeRange(_pointer + 1, _states.length);
    _states.add(state);
    _pointer++;
  }

  void playMove(int col, int row) {
    final state = current;
    if (state.phase != GamePhase.playing) {
      throw const IllegalMoveException('game is not in playing phase');
    }
    final outcome = GoRules.play(
      board: state.board,
      col: col,
      row: row,
      color: state.toMove,
      forbiddenHashes: state.positionHashes,
    );
    final prisoners = Map<Stone, int>.of(state.prisoners);
    prisoners[state.toMove] =
        (prisoners[state.toMove] ?? 0) + outcome.captured.length;

    _pushState(
      GameState(
        board: outcome.board,
        toMove: state.toMove.opponent,
        lastMove: GoMove.play(state.toMove, col, row),
        lastCaptured: outcome.captured,
        consecutivePasses: 0,
        phase: GamePhase.playing,
        prisoners: prisoners,
        deadStones: const {},
        resignedBy: null,
        positionHashes: {...state.positionHashes, outcome.board.zobristHash},
      ),
    );
  }

  void pass() {
    final state = current;
    if (state.phase != GamePhase.playing) {
      throw const IllegalMoveException('game is not in playing phase');
    }
    final passes = state.consecutivePasses + 1;
    _pushState(
      GameState(
        board: state.board,
        toMove: state.toMove.opponent,
        lastMove: GoMove.pass(state.toMove),
        lastCaptured: const {},
        consecutivePasses: passes,
        phase: passes >= 2 ? GamePhase.scoring : GamePhase.playing,
        prisoners: state.prisoners,
        deadStones: const {},
        resignedBy: null,
        positionHashes: state.positionHashes,
      ),
    );
  }

  void resign() {
    final state = current;
    if (state.phase == GamePhase.finished) {
      throw const IllegalMoveException('game already finished');
    }
    _pushState(
      GameState(
        board: state.board,
        toMove: state.toMove,
        lastMove: GoMove.resign(state.toMove),
        lastCaptured: const {},
        consecutivePasses: state.consecutivePasses,
        phase: GamePhase.finished,
        prisoners: state.prisoners,
        deadStones: state.deadStones,
        resignedBy: state.toMove,
        positionHashes: state.positionHashes,
      ),
    );
  }

  void undo() {
    if (canUndo) _pointer--;
  }

  void redo() {
    if (canRedo) _pointer++;
  }

  /// Toggles the alive/dead marking of the whole group at ([col], [row])
  /// during scoring. This refines the current position rather than playing
  /// a move, so it does not create a new history entry.
  void toggleDeadGroup(int col, int row) {
    final state = current;
    if (state.phase != GamePhase.scoring) {
      throw const IllegalMoveException('not in scoring phase');
    }
    if (!state.board.isOnBoard(col, row)) return;
    final idx = state.board.indexOf(col, row);
    if (state.board.stoneAtIndex(idx) == Stone.empty) return;

    final group = state.board.groupAt(idx);
    final dead = Set<int>.of(state.deadStones);
    if (group.stones.every(dead.contains)) {
      dead.removeAll(group.stones);
    } else {
      dead.addAll(group.stones);
    }
    _states[_pointer] = GameState(
      board: state.board,
      toMove: state.toMove,
      lastMove: state.lastMove,
      lastCaptured: state.lastCaptured,
      consecutivePasses: state.consecutivePasses,
      phase: state.phase,
      prisoners: state.prisoners,
      deadStones: dead,
      resignedBy: state.resignedBy,
      positionHashes: state.positionHashes,
    );
  }

  /// Leaves scoring mode to keep playing (e.g. dead-stone markers were
  /// wrong), resetting the pass count so two fresh passes are required
  /// again to re-enter scoring.
  void resumePlaying() {
    final state = current;
    if (state.phase != GamePhase.scoring) return;
    _states[_pointer] = GameState(
      board: state.board,
      toMove: state.toMove,
      lastMove: state.lastMove,
      lastCaptured: state.lastCaptured,
      consecutivePasses: 0,
      phase: GamePhase.playing,
      prisoners: state.prisoners,
      deadStones: const {},
      resignedBy: state.resignedBy,
      positionHashes: state.positionHashes,
    );
  }

  void finishScoring() {
    final state = current;
    if (state.phase != GamePhase.scoring) {
      throw const IllegalMoveException('not in scoring phase');
    }
    _states[_pointer] = GameState(
      board: state.board,
      toMove: state.toMove,
      lastMove: state.lastMove,
      lastCaptured: state.lastCaptured,
      consecutivePasses: state.consecutivePasses,
      phase: GamePhase.finished,
      prisoners: state.prisoners,
      deadStones: state.deadStones,
      resignedBy: state.resignedBy,
      positionHashes: state.positionHashes,
    );
  }

  ScoreResult computeScore() {
    final state = current;
    return Scoring.score(
      board: state.board,
      deadStones: state.deadStones,
      rule: scoringRule,
      komi: komi,
      prisoners: state.prisoners,
    );
  }
}
