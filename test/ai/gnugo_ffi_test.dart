import 'package:flutter_test/flutter_test.dart';
import 'package:gochess/ai/gnugo_bindings.dart';
import 'package:gochess/ai/gnugo_ffi.dart';
import 'package:gochess/core/board.dart';
import 'package:gochess/core/game.dart';
import 'package:gochess/core/rules.dart';

void main() {
  test('GnuGoBindings.tryLoad returns null off-Android (libgnugo.so is '
      'only built for Android - see native/gnugo/)', () {
    // This test runs on the desktop test runner, so Platform.isAndroid is
    // false and no attempt is made to load a native library at all.
    expect(GnuGoBindings.tryLoad(), isNull);
  });

  test('createHardAi falls back to a working AiPlayer off-Android', () async {
    final game = Game(boardSize: 9);
    final ai = createHardAi(boardSize: game.boardSize, komi: game.komi);

    final move = await ai.genMove(game.current, const Duration(seconds: 5));
    expect(move.isPlay, isTrue);
    expect(
      GoRules.isLegal(
        board: game.current.board,
        col: move.col!,
        row: move.row!,
        color: Stone.black,
        forbiddenHashes: game.current.positionHashes,
      ),
      isTrue,
    );
  });
}
