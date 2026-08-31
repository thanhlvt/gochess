import 'dart:ffi';
import 'dart:io';

/// Hand-written dart:ffi bindings for native/gnugo/gnugo_api.h.
///
/// The go-ai-engine skill calls for `package:ffigen`-generated bindings,
/// but this environment has no working `libclang` for ffigen to run
/// against. The header exposes exactly 5 functions with only `int`/
/// `double`/`int*` parameters, so hand-writing the typedefs is simple and
/// just as correct - if ffigen becomes available later, regenerating from
/// gnugo_api.h should produce an equivalent API.
typedef GnuGoInitNative = Void Function();
typedef GnuGoInitDart = void Function();

typedef GnuGoNewGameNative =
    Void Function(Int32 boardsize, Double komi, Int32 level);
typedef GnuGoNewGameDart = void Function(int boardsize, double komi, int level);

typedef GnuGoPlayMoveNative = Void Function(Int32 color, Int32 x, Int32 y);
typedef GnuGoPlayMoveDart = void Function(int color, int x, int y);

typedef GnuGoAddStoneNative = Void Function(Int32 color, Int32 x, Int32 y);
typedef GnuGoAddStoneDart = void Function(int color, int x, int y);

typedef GnuGoGenerateMoveNative =
    Int32 Function(Int32 color, Pointer<Int32> outX, Pointer<Int32> outY);
typedef GnuGoGenerateMoveDart =
    int Function(int color, Pointer<Int32> outX, Pointer<Int32> outY);

class GnuGoBindings {
  static const int black = 1;
  static const int white = 2;

  final GnuGoInitDart init;
  final GnuGoNewGameDart newGame;
  final GnuGoPlayMoveDart playMove;
  final GnuGoAddStoneDart addStone;
  final GnuGoGenerateMoveDart generateMove;

  GnuGoBindings._({
    required this.init,
    required this.newGame,
    required this.playMove,
    required this.addStone,
    required this.generateMove,
  });

  factory GnuGoBindings(DynamicLibrary lib) {
    return GnuGoBindings._(
      init: lib.lookupFunction<GnuGoInitNative, GnuGoInitDart>(
        'gnugo_api_init',
      ),
      newGame: lib.lookupFunction<GnuGoNewGameNative, GnuGoNewGameDart>(
        'gnugo_api_new_game',
      ),
      playMove: lib.lookupFunction<GnuGoPlayMoveNative, GnuGoPlayMoveDart>(
        'gnugo_api_play_move',
      ),
      addStone: lib.lookupFunction<GnuGoAddStoneNative, GnuGoAddStoneDart>(
        'gnugo_api_add_stone',
      ),
      generateMove: lib
          .lookupFunction<GnuGoGenerateMoveNative, GnuGoGenerateMoveDart>(
            'gnugo_api_generate_move',
          ),
    );
  }

  /// Attempts to load libgnugo.so for the current platform. Returns null if
  /// unsupported (anything but Android right now - see native/gnugo/) or if
  /// loading fails for any reason, so callers can fall back gracefully
  /// (per PLAN.md's documented fallback: strengthened MCTS).
  static GnuGoBindings? tryLoad() {
    if (!Platform.isAndroid) return null;
    try {
      final lib = DynamicLibrary.open('libgnugo.so');
      return GnuGoBindings(lib);
    } catch (_) {
      return null;
    }
  }
}
