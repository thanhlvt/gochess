import 'package:audioplayers/audioplayers.dart';

/// Plays the placement/capture sound effects (assets/sounds/*.wav),
/// respecting the sound-enabled setting. One player per effect so
/// overlapping sounds (e.g. a fast capture) don't cut each other off.
class SoundService {
  final AudioPlayer _clickPlayer = AudioPlayer();
  final AudioPlayer _capturePlayer = AudioPlayer();

  SoundService() {
    _clickPlayer.setPlayerMode(PlayerMode.lowLatency);
    _capturePlayer.setPlayerMode(PlayerMode.lowLatency);
  }

  Future<void> playClick() =>
      _clickPlayer.play(AssetSource('sounds/click.wav'));

  Future<void> playCapture() =>
      _capturePlayer.play(AssetSource('sounds/capture.wav'));

  void dispose() {
    _clickPlayer.dispose();
    _capturePlayer.dispose();
  }
}
