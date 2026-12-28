// Deterministic additive synthesis for the four Kids feedback effects.
//
// Every sound is built from plain sine partials with smooth exponential
// envelopes. No samples, recordings, melodies or third-party sounds are used.
// Running `dart run tool/generate_effect_sounds.dart` reproduces the bundled
// assets byte-for-byte; test/audio_phase2_test.dart checks that.
import 'dart:math' as math;
import 'dart:typed_data';

import 'package:telugu_padakeli/services/pcm_wav.dart';

const effectSampleRate = 44100;

/// Peak ceiling: −6 dBFS leaves headroom and prevents clipping.
const effectPeakCeiling = 0.5;

/// Target RMS of about −22 dBFS for consistent, comfortable loudness.
const effectTargetRms = 0.08;

class EffectRecipe {
  const EffectRecipe(this.name, this.seconds, this.description, this.render);

  final String name;
  final double seconds;
  final String description;
  final void Function(Float64List buffer) render;
}

/// Adds a bell-like tone: sine partials, short attack, exponential decay and
/// an optional linear pitch glide.
void _tone(
  Float64List buffer, {
  required double start,
  required double frequency,
  required double amplitude,
  required double decay,
  double attack = 0.004,
  double glideTo = 0,
  double length = double.infinity,
  List<(double, double)> partials = const [(1, 1)],
}) {
  final first = (start * effectSampleRate).round();
  final last = math.min(
    buffer.length,
    length.isFinite
        ? first + (length * effectSampleRate).round()
        : buffer.length,
  );
  final phases = List<double>.filled(partials.length, 0);
  for (var i = first; i < last; i++) {
    final t = (i - first) / effectSampleRate;
    final progress = length.isFinite ? t / length : 0.0;
    final f = glideTo > 0
        ? frequency + (glideTo - frequency) * progress
        : frequency;
    final envelope =
        (t < attack ? t / attack : 1.0) *
        math.exp(-(t - math.min(t, attack)) / decay);
    var sample = 0.0;
    for (var p = 0; p < partials.length; p++) {
      final (multiple, weight) = partials[p];
      phases[p] += 2 * math.pi * f * multiple / effectSampleRate;
      sample += weight * math.sin(phases[p]);
    }
    buffer[i] += amplitude * envelope * sample;
  }
}

const _bell = [(1.0, 1.0), (2.0, 0.22), (3.0, 0.06)];

/// Gentle, bright rising two-tone chime (~340 ms).
void _correct(Float64List b) {
  _tone(
    b,
    start: 0,
    frequency: 784,
    amplitude: 0.6,
    decay: 0.09,
    partials: _bell,
  );
  _tone(
    b,
    start: 0.085,
    frequency: 1175,
    amplitude: 0.55,
    decay: 0.08,
    partials: _bell,
  );
}

/// Soft neutral "boop" with a slight downward glide, no harsh harmonics (~240 ms).
void _retry(Float64List b) {
  _tone(
    b,
    start: 0,
    frequency: 392,
    glideTo: 330,
    length: 0.24,
    amplitude: 0.7,
    attack: 0.018,
    decay: 0.09,
    partials: const [(1, 1), (2, 0.12)],
  );
}

/// Warm rising four-note bell arpeggio with a soft held chord (~900 ms).
void _completion(Float64List b) {
  const notes = [523.25, 659.25, 783.99, 1046.5];
  for (var i = 0; i < notes.length; i++) {
    _tone(
      b,
      start: i * 0.11,
      frequency: notes[i],
      amplitude: 0.42,
      decay: i == notes.length - 1 ? 0.24 : 0.16,
      partials: _bell,
    );
  }
  for (final note in [523.25, 659.25, 783.99]) {
    _tone(
      b,
      start: 0.33,
      frequency: note,
      amplitude: 0.12,
      attack: 0.05,
      decay: 0.22,
    );
  }
}

/// Soft magical sparkle: deterministic high pings over a gentle shimmer (~560 ms).
void _reward(Float64List b) {
  _tone(
    b,
    start: 0,
    frequency: 1318.5,
    amplitude: 0.22,
    attack: 0.02,
    decay: 0.16,
  );
  // Fixed-seed linear congruential generator keeps the output reproducible.
  var seed = 20261227;
  double next() {
    seed = (seed * 1103515245 + 12345) & 0x7fffffff;
    return seed / 0x7fffffff;
  }

  for (var i = 0; i < 9; i++) {
    _tone(
      b,
      start: 0.02 + i * 0.042 + next() * 0.012,
      frequency: 1800 + next() * 1800,
      amplitude: 0.34 - i * 0.022,
      attack: 0.002,
      decay: 0.045,
      partials: const [(1, 1), (2.01, 0.12)],
    );
  }
}

final effectRecipes = <EffectRecipe>[
  EffectRecipe(
    'correct',
    0.34,
    'Rising two-tone sine chime, G5 then D6, '
        'exponential decay ~90 ms.',
    _correct,
  ),
  EffectRecipe(
    'retry',
    0.24,
    'Single soft sine tone gliding 392→330 Hz with '
        '18 ms attack; no buzzer harmonics.',
    _retry,
  ),
  EffectRecipe(
    'completion',
    0.90,
    'Four-note C-major bell arpeggio '
        '(C5 E5 G5 C6, 110 ms apart) over a quiet held triad.',
    _completion,
  ),
  EffectRecipe(
    'reward',
    0.56,
    'Nine fixed-seed pseudo-random 1.8–3.6 kHz '
        'sine pings over a soft E6 shimmer.',
    _reward,
  ),
];

/// Renders [recipe] to normalized mono 16-bit PCM WAV bytes.
Uint8List renderEffect(EffectRecipe recipe) {
  final buffer = Float64List((recipe.seconds * effectSampleRate).round());
  recipe.render(buffer);
  // Short fades guarantee click-free starts and ends.
  final fadeIn = (0.002 * effectSampleRate).round();
  final fadeOut = (0.03 * effectSampleRate).round();
  for (var i = 0; i < fadeIn; i++) {
    buffer[i] *= i / fadeIn;
  }
  for (var i = 0; i < fadeOut; i++) {
    buffer[buffer.length - 1 - i] *= i / fadeOut;
  }
  var peak = 0.0;
  var energy = 0.0;
  for (final value in buffer) {
    peak = math.max(peak, value.abs());
    energy += value * value;
  }
  final rms = math.sqrt(energy / buffer.length);
  final gain = math.min(effectTargetRms / rms, effectPeakCeiling / peak);
  final samples = Int16List(buffer.length);
  for (var i = 0; i < buffer.length; i++) {
    samples[i] = (buffer[i] * gain * 32767).round().clamp(-32767, 32767);
  }
  return PcmWav.encode(samples, sampleRate: effectSampleRate);
}
