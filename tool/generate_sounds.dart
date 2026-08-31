// Generates assets/sounds/click.wav and capture.wav: short synthesized
// tones (a decaying sine wave), so the app ships real audio files without
// depending on external assets. Run with: dart run tool/generate_sounds.dart
import 'dart:io';
import 'dart:math' as math;
import 'dart:typed_data';

const _sampleRate = 44100;

void main() {
  _writeWav(
    'assets/sounds/click.wav',
    _tone(frequencyHz: 900, durationMs: 70, fadeOutMs: 45),
  );
  _writeWav(
    'assets/sounds/capture.wav',
    _tone(frequencyHz: 500, durationMs: 160, fadeOutMs: 110),
  );
  stdout.writeln('Wrote assets/sounds/click.wav and capture.wav');
}

/// A single decaying sine tone: full volume at the start, linearly fading
/// to silence over the last [fadeOutMs] milliseconds.
Int16List _tone({
  required double frequencyHz,
  required int durationMs,
  required int fadeOutMs,
}) {
  final sampleCount = (_sampleRate * durationMs / 1000).round();
  final fadeStart = sampleCount - (_sampleRate * fadeOutMs / 1000).round();
  final samples = Int16List(sampleCount);
  for (var i = 0; i < sampleCount; i++) {
    final t = i / _sampleRate;
    var amplitude = 1.0;
    if (i > fadeStart) {
      amplitude = (sampleCount - i) / (sampleCount - fadeStart);
    }
    final value = math.sin(2 * math.pi * frequencyHz * t) * amplitude;
    samples[i] = (value * 20000).round().clamp(-32768, 32767);
  }
  return samples;
}

void _writeWav(String path, Int16List samples) {
  final dataBytes = samples.buffer.asUint8List();
  final byteRate = _sampleRate * 2; // mono, 16-bit
  final blockAlign = 2;

  final header = BytesBuilder();
  void writeString(String s) => header.add(s.codeUnits);
  void writeUint32(int v) => header.add([
    v & 0xff,
    (v >> 8) & 0xff,
    (v >> 16) & 0xff,
    (v >> 24) & 0xff,
  ]);
  void writeUint16(int v) => header.add([v & 0xff, (v >> 8) & 0xff]);

  writeString('RIFF');
  writeUint32(36 + dataBytes.length);
  writeString('WAVE');
  writeString('fmt ');
  writeUint32(16); // fmt chunk size
  writeUint16(1); // PCM
  writeUint16(1); // mono
  writeUint32(_sampleRate);
  writeUint32(byteRate);
  writeUint16(blockAlign);
  writeUint16(16); // bits per sample
  writeString('data');
  writeUint32(dataBytes.length);

  final file = File(path);
  file.createSync(recursive: true);
  final sink = file.openSync(mode: FileMode.write);
  sink.writeFromSync(header.toBytes());
  sink.writeFromSync(dataBytes);
  sink.closeSync();
}
