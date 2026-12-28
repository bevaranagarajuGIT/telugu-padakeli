import 'dart:async';
import 'dart:convert';
import 'dart:io';
import 'dart:math' as math;
import 'dart:typed_data';

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:provider/provider.dart';
import 'package:telugu_padakeli/core/app_settings_controller.dart';
import 'package:telugu_padakeli/core/learning_progress.dart';
import 'package:telugu_padakeli/screens/settings_screen.dart';
import 'package:telugu_padakeli/services/engagement_audio_manager.dart';
import 'package:telugu_padakeli/services/learning_store.dart';
import 'package:telugu_padakeli/services/pcm_wav.dart';
import 'package:telugu_padakeli/services/pronunciation_audio_manager.dart';

import '../tool/effect_synthesis.dart';
import '../tool/pronunciation_recordings.dart';

/// Synthetic test-only tone; never a shipped asset or pronunciation.
Uint8List _tone({
  double seconds = 0.6,
  double lead = 0.05,
  double tail = 0.05,
  double amplitude = 0.3,
  int rate = 44100,
  int channels = 1,
  double frequency = 440,
}) {
  final frames = ((lead + seconds + tail) * rate).round();
  final samples = Int16List(frames * channels);
  for (var f = 0; f < frames; f++) {
    final t = f / rate;
    final value = t < lead || t > lead + seconds
        ? 0
        : (amplitude * 32767 * math.sin(2 * math.pi * frequency * t))
              .round()
              .clamp(-32767, 32767);
    for (var c = 0; c < channels; c++) {
      samples[f * channels + c] = value;
    }
  }
  return PcmWav.encode(samples, sampleRate: rate, channels: channels);
}

class _EffectBundle extends CachingAssetBundle {
  _EffectBundle(this.assets);
  final Map<String, Uint8List> assets;
  final requested = <String>[];

  @override
  Future<ByteData> load(String key) async {
    requested.add(key);
    final bytes = assets[key];
    if (bytes == null) throw FlutterError('Unable to load asset: "$key".');
    return ByteData.sublistView(bytes);
  }
}

Map<String, Uint8List> _validEffects() => {
  for (final asset in engagementCueAssets.values) asset: _tone(seconds: 0.3),
};

class _FakePlayer implements EffectPlayer {
  final errorController = StreamController<Object>.broadcast();
  final calls = <String>[];
  Completer<void>? setAssetBarrier;
  bool failSetAsset = false;
  int disposals = 0;

  @override
  Stream<Object> get errors => errorController.stream;

  @override
  Future<void> setAsset(String asset) async {
    calls.add('set $asset');
    await setAssetBarrier?.future;
    if (failSetAsset) {
      throw PlatformException(code: 'MediaPlayer', message: 'test failure');
    }
  }

  @override
  Future<void> resume() async => calls.add('resume');

  @override
  Future<void> stop() async => calls.add('stop');

  @override
  Future<void> dispose() async {
    disposals++;
    calls.add('dispose');
    await errorController.close();
  }
}

class _RecordingBackend implements EngagementAudioBackend {
  @override
  bool hasApprovedAssets = true;
  final cues = <EngagementCue>[];
  int stops = 0;

  @override
  Future<void> play(EngagementCue cue) async => cues.add(cue);

  @override
  Future<void> stop() async => stops++;

  @override
  Future<void> dispose() async {}
}

class _Clock {
  Duration now = const Duration(seconds: 10);
  Duration call() => now;
  void advance(int milliseconds) => now += Duration(milliseconds: milliseconds);
}

class _SpeechBackend
    implements PronunciationBackend, PronunciationPlaybackCompletion {
  final errorController = StreamController<Object>.broadcast();
  final completionController = StreamController<void>.broadcast();
  final played = <String>[];
  bool fail = false;

  @override
  Stream<Object> get playbackErrors => errorController.stream;

  @override
  Stream<void> get completions => completionController.stream;

  @override
  Future<void> play(String asset) async {
    if (fail) throw PlatformException(code: 'speech-test-failure');
    played.add(asset);
  }

  @override
  Future<void> stop() async {}

  @override
  Future<void> dispose() async {
    await errorController.close();
    await completionController.close();
  }
}

class _SpeechBundle extends CachingAssetBundle {
  _SpeechBundle(this.status);
  final String status;
  final requested = <String>[];

  @override
  Future<ByteData> load(String key) async {
    requested.add(key);
    if (key == 'assets/data/pronunciation_pack.json') {
      final entry = <String, dynamic>{
        'id': 'letter-a',
        'text': 'అ',
        'asset': 'assets/audio/pronunciation/letter-a.wav',
        'status': status,
        if (status == 'reviewed') ...{
          'nativeSpeakerReviewed': true,
          'distributionPermission': true,
          'license': 'Test fixture only; not a human recording.',
        },
      };
      return ByteData.sublistView(
        Uint8List.fromList(
          utf8.encode(
            jsonEncode({
              'version': 1,
              'language': 'te-IN',
              'clips': [entry],
            }),
          ),
        ),
      );
    }
    return ByteData.sublistView(_tone());
  }
}

Future<void> _flush() async {
  for (var i = 0; i < 12; i++) {
    await Future<void>.value();
  }
}

List<FlutterErrorDetails> _captureErrors() {
  final errors = <FlutterErrorDetails>[];
  final original = FlutterError.onError;
  FlutterError.onError = errors.add;
  addTearDown(() => FlutterError.onError = original);
  return errors;
}

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  group('original bundled effects', () {
    const ranges = {
      'correct': (200, 400),
      'retry': (150, 300),
      'completion': (600, 1000),
      'reward': (400, 700),
    };

    test('are valid, short, unclipped and similarly loud', () {
      final rms = <double>[];
      for (final MapEntry(key: name, value: (low, high)) in ranges.entries) {
        final wav = PcmWav.parse(
          File('assets/audio/effects/$name.wav').readAsBytesSync(),
        );
        expect(wav.channels, 1, reason: name);
        expect(wav.sampleRate, 44100, reason: name);
        expect(
          wav.duration.inMilliseconds,
          inInclusiveRange(low, high),
          reason: name,
        );
        var peak = 0;
        var energy = 0.0;
        for (final s in wav.samples) {
          peak = math.max(peak, s.abs());
          energy += (s / 32768) * (s / 32768);
        }
        // Peak between −20 and −6 dBFS: audible with headroom, never clipped.
        expect(peak, inInclusiveRange(3277, 16384), reason: name);
        rms.add(
          20 * math.log(math.sqrt(energy / wav.samples.length)) / math.ln10,
        );
        // Click-free edges.
        expect(wav.samples.first.abs(), lessThan(200), reason: name);
        expect(wav.samples.last.abs(), lessThan(200), reason: name);
      }
      expect(rms.reduce(math.max) - rms.reduce(math.min), lessThan(6));
    });

    test('are reproduced byte-for-byte by the documented generator', () {
      for (final recipe in effectRecipes) {
        expect(
          renderEffect(recipe),
          File('assets/audio/effects/${recipe.name}.wav').readAsBytesSync(),
          reason: recipe.name,
        );
      }
    });

    test('are registered in the app bundle and verified on load', () async {
      final backend = AssetEngagementAudioBackend(
        createPlayer: () => fail('Loading must not create a player.'),
      );
      expect(backend.hasApprovedAssets, isFalse);
      expect(await backend.load(), isTrue);
      expect(backend.hasApprovedAssets, isTrue);
      await backend.dispose();
      expect(backend.hasApprovedAssets, isFalse);
    });
  });

  group('asset backend', () {
    test('reuses one lazily created player for every cue', () async {
      var created = 0;
      final player = _FakePlayer();
      final backend = AssetEngagementAudioBackend(
        bundle: _EffectBundle(_validEffects()),
        createPlayer: () {
          created++;
          return player;
        },
      );
      await backend.load();
      expect(created, 0);
      for (final cue in EngagementCue.values) {
        await backend.play(cue);
      }
      expect(created, 1);
      expect(
        player.calls.where((c) => c.startsWith('set ')),
        engagementCueAssets.values.map((a) => 'set $a'),
      );
      expect(player.calls.where((c) => c == 'resume'), hasLength(4));
      await backend.dispose();
      await backend.dispose();
      expect(player.disposals, 1);
      await backend.play(EngagementCue.correct);
      expect(created, 1);
    });

    for (final (label, assets) in [
      (
        'missing',
        {..._validEffects()}..remove(engagementCueAssets[EngagementCue.reward]),
      ),
      (
        'corrupted',
        {
          ..._validEffects(),
          engagementCueAssets[EngagementCue.retry]!: Uint8List.fromList(
            _tone().sublist(0, 60),
          ),
        },
      ),
    ]) {
      test('$label effect falls back to silence and is reported', () async {
        final errors = _captureErrors();
        var created = 0;
        final backend = AssetEngagementAudioBackend(
          bundle: _EffectBundle(assets),
          createPlayer: () {
            created++;
            return _FakePlayer();
          },
        );
        expect(await backend.load(), isFalse);
        expect(backend.readiness.value, isFalse);
        expect(errors.single.library, 'Engagement audio');
        final settings = AppSettingsController()..setSoundEnabled(true);
        final audio = EngagementAudioManager(settings, backend: backend);
        audio.play(EngagementCue.correct, isForeground: true);
        await _flush();
        expect(created, 0);
        expect(audio.availability.value, isFalse);
        audio.dispose();
        await _flush();
        settings.dispose();
      });
    }

    test('stop cancels a pending start before it becomes audible', () async {
      final player = _FakePlayer()..setAssetBarrier = Completer<void>();
      final backend = AssetEngagementAudioBackend(
        bundle: _EffectBundle(_validEffects()),
        createPlayer: () => player,
      );
      await backend.load();
      final playing = backend.play(EngagementCue.completion);
      await _flush();
      final stopping = backend.stop();
      player.setAssetBarrier!.complete();
      await playing;
      await stopping;
      expect(player.calls, isNot(contains('resume')));
      expect(player.calls.last, 'stop');
      await backend.dispose();
    });

    test('playback errors are reported and never break later cues', () async {
      final errors = _captureErrors();
      final player = _FakePlayer();
      final backend = AssetEngagementAudioBackend(
        bundle: _EffectBundle(_validEffects()),
        createPlayer: () => player,
      );
      await backend.load();
      final settings = AppSettingsController()..setSoundEnabled(true);
      final clock = _Clock();
      final audio = EngagementAudioManager(
        settings,
        backend: backend,
        clock: clock.call,
      );
      player.failSetAsset = true;
      audio.play(EngagementCue.correct, isForeground: true);
      await _flush();
      expect(errors.single.library, 'Engagement audio');
      player.errorController.add(StateError('decoder lost'));
      await _flush();
      expect(errors, hasLength(2));
      player.failSetAsset = false;
      clock.advance(400);
      audio.play(EngagementCue.retry, isForeground: true);
      await _flush();
      expect(player.calls.last, 'resume');
      audio.dispose();
      await _flush();
      expect(player.disposals, 1);
      settings.dispose();
    });
  });

  group('engagement manager', () {
    late AppSettingsController settings;
    late _RecordingBackend backend;
    late _Clock clock;
    late EngagementAudioManager audio;

    setUp(() {
      settings = AppSettingsController();
      backend = _RecordingBackend();
      clock = _Clock();
      audio = EngagementAudioManager(
        settings,
        backend: backend,
        clock: clock.call,
      );
    });

    tearDown(() async {
      audio.dispose();
      await _flush();
      settings.dispose();
    });

    test('default-off plays nothing; enabled plays all four cues', () async {
      for (final cue in EngagementCue.values) {
        audio.play(cue, isForeground: true);
      }
      await _flush();
      expect(backend.cues, isEmpty);
      settings.setSoundEnabled(true);
      for (final cue in EngagementCue.values) {
        audio.play(cue, isForeground: true);
        await _flush();
        clock.advance(1000);
      }
      expect(backend.cues, EngagementCue.values);
    });

    test('rapid repeated taps produce one cue per window', () async {
      settings.setSoundEnabled(true);
      for (var i = 0; i < 10; i++) {
        audio.play(EngagementCue.retry, isForeground: true);
        clock.advance(25);
      }
      await _flush();
      expect(backend.cues, [EngagementCue.retry]);
      clock.advance(EngagementAudioManager.duplicateWindow.inMilliseconds);
      audio.play(EngagementCue.retry, isForeground: true);
      await _flush();
      expect(backend.cues, [EngagementCue.retry, EngagementCue.retry]);
    });

    test('celebrations are not cut off by lower-priority cues', () async {
      settings.setSoundEnabled(true);
      audio.play(EngagementCue.correct, isForeground: true);
      await _flush();
      audio.play(EngagementCue.reward, isForeground: true);
      await _flush();
      clock.advance(200);
      audio.play(EngagementCue.correct, isForeground: true);
      audio.play(EngagementCue.completion, isForeground: true);
      await _flush();
      expect(backend.cues, [EngagementCue.correct, EngagementCue.reward]);
      clock.advance(600);
      audio.play(EngagementCue.correct, isForeground: true);
      await _flush();
      expect(backend.cues.last, EngagementCue.correct);
    });

    test(
      'interruptions and backgrounding stop; resume never replays',
      () async {
        settings.setSoundEnabled(true);
        for (final state in [
          AppLifecycleState.inactive,
          AppLifecycleState.hidden,
          AppLifecycleState.paused,
        ]) {
          audio.play(EngagementCue.completion, isForeground: true);
          await _flush();
          final stops = backend.stops;
          final played = backend.cues.length;
          audio.didChangeAppLifecycleState(state);
          audio.play(EngagementCue.reward, isForeground: true);
          audio.didChangeAppLifecycleState(AppLifecycleState.resumed);
          await _flush();
          expect(backend.stops, greaterThan(stops), reason: state.name);
          expect(backend.cues, hasLength(played), reason: state.name);
          clock.advance(1000);
        }
      },
    );
  });

  group('pronunciation priority', () {
    test('speech stops effects and blocks new ones until it ends', () async {
      final settings = AppSettingsController()..setSoundEnabled(true);
      final speechBackend = _SpeechBackend();
      final speech = PronunciationAudioManager(
        backend: speechBackend,
        bundle: _SpeechBundle('reviewed'),
      );
      await speech.load();
      final effects = _RecordingBackend();
      final clock = _Clock();
      final audio = EngagementAudioManager(
        settings,
        backend: effects,
        speech: speech,
        clock: clock.call,
      );
      audio.play(EngagementCue.reward, isForeground: true);
      await _flush();
      final stops = effects.stops;
      await speech.play('అ', isForeground: true);
      expect(speech.isSpeaking, isTrue);
      expect(effects.stops, greaterThan(stops));
      clock.advance(1000);
      audio.play(EngagementCue.completion, isForeground: true);
      await _flush();
      expect(effects.cues, [EngagementCue.reward]);

      speechBackend.completionController.add(null);
      await _flush();
      expect(speech.isSpeaking, isFalse);
      audio.play(EngagementCue.completion, isForeground: true);
      await _flush();
      expect(effects.cues.last, EngagementCue.completion);

      for (final end in <Future<void> Function()>[
        () async => speech.stop(),
        () async => speech.didChangeAppLifecycleState(AppLifecycleState.paused),
        () async {
          speechBackend.fail = true;
          final errors = _captureErrors();
          await speech.play('అ', isForeground: true);
          expect(errors.single.library, 'Telugu pronunciation');
          speechBackend.fail = false;
        },
      ]) {
        speech.didChangeAppLifecycleState(AppLifecycleState.resumed);
        await speech.play('అ', isForeground: true);
        await end();
        expect(speech.isSpeaking, isFalse);
      }
      audio.dispose();
      speech.dispose();
      await _flush();
      settings.dispose();
    });

    test(
      'a present but unapproved recording is never loaded or exposed',
      () async {
        final bundle = _SpeechBundle('pending-recording');
        final backend = _SpeechBackend();
        final speech = PronunciationAudioManager(
          backend: backend,
          bundle: bundle,
        );
        await speech.load();
        expect(speech.hasRecording('అ'), isFalse);
        expect(bundle.requested, ['assets/data/pronunciation_pack.json']);
        await speech.play('అ', isForeground: true);
        expect(backend.played, isEmpty);
        expect(speech.isSpeaking, isFalse);
        speech.dispose();
        await _flush();
      },
    );
  });

  group('settings', () {
    Future<(AppSettingsController, _RecordingBackend)> pump(
      WidgetTester tester, {
      required bool available,
      LearningProgress? progress,
    }) async {
      final settings = AppSettingsController(progress: progress);
      final backend = _RecordingBackend()..hasApprovedAssets = available;
      final audio = EngagementAudioManager(settings, backend: backend);
      addTearDown(() {
        audio.dispose();
        settings.dispose();
      });
      await tester.pumpWidget(
        MultiProvider(
          providers: [
            ChangeNotifierProvider.value(value: settings),
            if (progress != null) ChangeNotifierProvider.value(value: progress),
            Provider.value(value: audio),
          ],
          child: const MaterialApp(home: SettingsScreen()),
        ),
      );
      await tester.pumpAndSettle();
      return (settings, backend);
    }

    final toggle = find.byKey(const ValueKey('sound-setting'));
    Finder preview(EngagementCue cue) =>
        find.byKey(ValueKey('sound-preview-${cue.name}'));

    testWidgets('available sounds describe themselves and preview when on', (
      tester,
    ) async {
      final (settings, backend) = await pump(tester, available: true);
      expect(find.textContaining('Short offline sounds'), findsOneWidget);
      expect(find.textContaining('not working playback'), findsNothing);
      expect(preview(EngagementCue.correct), findsNothing);
      await tester.ensureVisible(toggle);
      await tester.tap(toggle);
      await tester.pumpAndSettle();
      expect(settings.soundEnabled, isTrue);
      for (final cue in EngagementCue.values) {
        await tester.ensureVisible(preview(cue));
        await tester.tap(preview(cue));
        await tester.pump();
        expect(tester.getSize(preview(cue)).height, greaterThanOrEqualTo(48));
      }
      expect(backend.cues, EngagementCue.values);
      await tester.ensureVisible(toggle);
      await tester.tap(toggle);
      await tester.pumpAndSettle();
      expect(preview(EngagementCue.correct), findsNothing);
      expect(tester.takeException(), isNull);
    });

    testWidgets('unavailable sounds keep the honest notice and no preview', (
      tester,
    ) async {
      final (settings, _) = await pump(tester, available: false);
      settings.setSoundEnabled(true);
      await tester.pumpAndSettle();
      expect(find.textContaining('ప్రస్తుతం శబ్దాలు లేవు'), findsOneWidget);
      expect(find.textContaining('not working playback'), findsOneWidget);
      expect(preview(EngagementCue.reward), findsNothing);
    });

    testWidgets('restored ON preference plays; a fresh profile stays silent', (
      tester,
    ) async {
      final store = MemoryLearningStore();
      final first = LearningProgress(store, autoSave: false);
      await first.load();
      final (settings, _) = await pump(
        tester,
        available: true,
        progress: first,
      );
      expect(settings.soundEnabled, isFalse);
      await tester.ensureVisible(toggle);
      await tester.tap(toggle);
      await tester.pumpAndSettle();
      await first.flush();

      final reopened = LearningProgress(store, autoSave: false);
      await reopened.load();
      final restored = AppSettingsController(progress: reopened);
      final backend = _RecordingBackend();
      final audio = EngagementAudioManager(restored, backend: backend);
      audio.play(EngagementCue.correct, isForeground: true);
      await tester.pump();
      expect(backend.cues, [EngagementCue.correct]);
      audio.dispose();
      restored.dispose();

      final fresh = LearningProgress(MemoryLearningStore(), autoSave: false);
      await fresh.load();
      expect(AppSettingsController(progress: fresh).soundEnabled, isFalse);
    });
  });

  group('recording validation tool', () {
    test('flags corrupt, empty, short, silent-padded and clipped files', () {
      expect(analyzeRecording(_tone(), isWord: false).status, 'PASS');
      final cases = <String, (Uint8List, String)>{
        'corrupt': (_tone().sublist(0, 100), 'Corrupt or unsupported WAV'),
        'empty': (_tone(amplitude: 0), 'Empty or silent'),
        'short': (_tone(seconds: 0.05, lead: 0, tail: 0), 'Too short'),
        'padded': (_tone(lead: 2), 'Excessive leading silence'),
        'clipped': (_tone(amplitude: 1.4), 'Potential clipping'),
      };
      for (final MapEntry(key: name, value: (bytes, message))
          in cases.entries) {
        final result = analyzeRecording(bytes, isWord: true);
        expect(result.status, 'FAIL', reason: name);
        expect(result.errors.join(), contains(message), reason: name);
      }
      final stereo = analyzeRecording(
        _tone(rate: 22050, channels: 2),
        isWord: true,
      );
      expect(stereo.status, 'PASS WITH WARNINGS');
      expect(
        stereo.warnings.join(),
        allOf(contains('Stereo'), contains('22050')),
      );
    });

    test('import never approves, overwrites or accepts invalid files', () {
      final root = Directory.systemTemp.createTempSync('pronunciation_qa_');
      addTearDown(() => root.deleteSync(recursive: true));
      Map<String, dynamic> entry(String id, String text, {bool ok = false}) => {
        'id': id,
        'text': text,
        'asset': 'assets/audio/pronunciation/$id.wav',
        'status': ok ? 'reviewed' : 'pending-recording',
        if (ok) ...{
          'nativeSpeakerReviewed': true,
          'distributionPermission': true,
          'license': 'Fixture',
        },
      };
      final manifest = File('${root.path}/$manifestPath')
        ..createSync(recursive: true)
        ..writeAsStringSync(
          jsonEncode({
            'version': 1,
            'language': 'te-IN',
            'clips': [
              entry('letter-a', 'అ'),
              entry('letter-aa', 'ఆ'),
              entry('letter-i', 'ఇ'),
              entry('word-aavu', 'ఆవు', ok: true),
            ],
          }),
        );
      final manifestBefore = manifest.readAsBytesSync();
      final installed = Directory('${root.path}/$recordingDirectory')
        ..createSync(recursive: true);
      final approved = _tone(frequency: 300);
      File('${installed.path}/word-aavu.wav').writeAsBytesSync(approved);
      final source = Directory('${root.path}/incoming')..createSync();
      File(
        '${source.path}/letter-a.wav',
      ).writeAsBytesSync(_tone(frequency: 500));
      File(
        '${source.path}/letter-aa.wav',
      ).writeAsBytesSync(_tone(amplitude: 0));
      File('${source.path}/letter-i.wav').writeAsBytesSync(approved);
      File(
        '${source.path}/word-aavu.wav',
      ).writeAsBytesSync(_tone(frequency: 700));
      File('${source.path}/arati.mp3').writeAsBytesSync(_tone());

      final run = validateRecordings(root: root, source: source, import: true);
      expect(run.imported, ['letter-a.wav']);
      expect(manifest.readAsBytesSync(), manifestBefore);
      expect(
        File('${installed.path}/word-aavu.wav').readAsBytesSync(),
        approved,
      );
      expect(File('${installed.path}/letter-aa.wav').existsSync(), isFalse);
      expect(File('${installed.path}/letter-i.wav').existsSync(), isFalse);
      final rows = {for (final r in run.rows) r.entry.id: r};
      expect(rows['letter-aa']!.technicalStatus, 'FAIL');
      expect(rows['letter-i']!.analysis!.errors.join(), contains('Duplicate'));
      expect(rows['word-aavu']!.notes.join(), contains('ignored'));
      expect(run.problems.join(), contains('arati.mp3'));
      expect(run.hasErrors, isTrue);

      final csv = renderChecklistCsv(run);
      expect(csv, startsWith('\uFEFF'));
      expect(csv, contains('"అ","Vowel a (short)","letter-a.wav"'));
      expect(csv, contains('"IMPORTED"'));
      expect(RegExp('"letter-a",.*"PENDING","PENDING"').hasMatch(csv), isTrue);
    });
  });
}
