import 'dart:convert';
import 'dart:typed_data';

/// Decoded RIFF/WAVE container holding uncompressed signed 16-bit PCM.
///
/// Pure Dart so that the app, developer tools and tests share one parser.
class PcmWav {
  const PcmWav._({
    required this.channels,
    required this.sampleRate,
    required this.samples,
  });

  final int channels;
  final int sampleRate;

  /// Interleaved signed 16-bit samples.
  final Int16List samples;

  int get frameCount => samples.length ~/ channels;
  Duration get duration =>
      Duration(microseconds: frameCount * 1000000 ~/ sampleRate);

  /// Parses [bytes], throwing a [FormatException] that names the problem.
  ///
  /// Accepts the same limits as the pronunciation pack: PCM format 1,
  /// mono or stereo, 16–48 kHz, 16 bits, consistent block alignment and byte
  /// rate, an exactly sized RIFF container and nonempty whole sample frames.
  static PcmWav parse(Uint8List bytes) {
    final data = ByteData.sublistView(bytes);
    String tag(int offset) =>
        ascii.decode(bytes.sublist(offset, offset + 4), allowInvalid: true);
    if (bytes.length < 44) {
      throw const FormatException('File is too short to be a WAV recording.');
    }
    if (tag(0) != 'RIFF' || tag(8) != 'WAVE') {
      throw const FormatException('Not a RIFF/WAVE file.');
    }
    if (data.getUint32(4, Endian.little) + 8 != bytes.length) {
      throw const FormatException(
        'RIFF size does not match the file length (truncated or padded).',
      );
    }
    int? channels;
    int? rate;
    int? alignment;
    Uint8List? pcm;
    var offset = 12;
    while (offset + 8 <= bytes.length) {
      final size = data.getUint32(offset + 4, Endian.little);
      final start = offset + 8;
      if (start + size > bytes.length) {
        throw FormatException('Chunk "${tag(offset)}" extends past the file.');
      }
      final id = tag(offset);
      if (id == 'fmt ') {
        if (size < 16) throw const FormatException('fmt chunk is too short.');
        final format = data.getUint16(start, Endian.little);
        channels = data.getUint16(start + 2, Endian.little);
        rate = data.getUint32(start + 4, Endian.little);
        final byteRate = data.getUint32(start + 8, Endian.little);
        alignment = data.getUint16(start + 12, Endian.little);
        final bits = data.getUint16(start + 14, Endian.little);
        if (format != 1) {
          throw FormatException(
            'Audio format $format is not uncompressed PCM (1).',
          );
        }
        if (bits != 16) {
          throw FormatException('$bits-bit samples; 16-bit PCM is required.');
        }
        if (channels != 1 && channels != 2) {
          throw FormatException('$channels channels; use mono or stereo.');
        }
        if (rate < 16000 || rate > 48000) {
          throw FormatException('Sample rate $rate Hz is outside 16–48 kHz.');
        }
        if (alignment != channels * 2 || byteRate != rate * alignment) {
          throw const FormatException(
            'Block alignment or byte rate is inconsistent.',
          );
        }
      } else if (id == 'data') {
        pcm = bytes.sublist(start, start + size);
      }
      offset = start + size + size % 2;
    }
    if (offset != bytes.length) {
      throw const FormatException('Trailing bytes after the last chunk.');
    }
    if (channels == null || rate == null || alignment == null) {
      throw const FormatException('Missing fmt chunk.');
    }
    if (pcm == null || pcm.isEmpty) {
      throw const FormatException('Recording contains no audio samples.');
    }
    if (pcm.length % alignment != 0) {
      throw const FormatException('Audio data ends with a partial frame.');
    }
    final view = ByteData.sublistView(pcm);
    final samples = Int16List(pcm.length ~/ 2);
    for (var i = 0; i < samples.length; i++) {
      samples[i] = view.getInt16(i * 2, Endian.little);
    }
    return PcmWav._(channels: channels, sampleRate: rate, samples: samples);
  }

  /// Encodes interleaved 16-bit [samples] as a canonical 44-byte-header WAV.
  static Uint8List encode(
    Int16List samples, {
    required int sampleRate,
    int channels = 1,
  }) {
    final dataBytes = samples.length * 2;
    final out = ByteData(44 + dataBytes);
    void tag(int offset, String value) {
      for (var i = 0; i < 4; i++) {
        out.setUint8(offset + i, value.codeUnitAt(i));
      }
    }

    tag(0, 'RIFF');
    out.setUint32(4, 36 + dataBytes, Endian.little);
    tag(8, 'WAVE');
    tag(12, 'fmt ');
    out.setUint32(16, 16, Endian.little);
    out.setUint16(20, 1, Endian.little);
    out.setUint16(22, channels, Endian.little);
    out.setUint32(24, sampleRate, Endian.little);
    out.setUint32(28, sampleRate * channels * 2, Endian.little);
    out.setUint16(32, channels * 2, Endian.little);
    out.setUint16(34, 16, Endian.little);
    tag(36, 'data');
    out.setUint32(40, dataBytes, Endian.little);
    for (var i = 0; i < samples.length; i++) {
      out.setInt16(44 + i * 2, samples[i], Endian.little);
    }
    return out.buffer.asUint8List();
  }
}
