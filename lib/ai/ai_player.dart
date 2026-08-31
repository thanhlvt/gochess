import 'package:gochess/core/game.dart';

/// Common interface for every difficulty level. Implementations must never
/// block the calling isolate for long: Medium runs its search inside
/// `Isolate.run`, and Hard (future GNU Go FFI) will own a dedicated isolate.
/// UI code only ever talks to this interface, never to a concrete engine.
abstract class AiPlayer {
  /// Returns the move to play (or a pass) for `state.toMove`. Never mutates
  /// [state]; the caller is responsible for applying the result via `Game`.
  Future<GoMove> genMove(GameState state, Duration timeLimit);

  void dispose() {}
}
