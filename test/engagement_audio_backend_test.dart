import 'dart:async';

import 'package:audioplayers/audioplayers.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:telugu_padakeli/core/app_settings_controller.dart';
import 'package:telugu_padakeli/services/engagement_audio_manager.dart';

class _TestAudioCache extends AudioCache {
  @override
  Future<String> loadPath(String fileName) async => '/test-only/$fileName';
}

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();
  final messenger =
      TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger;
  const methods = MethodChannel('xyz.luan/audioplayers');
  const globalMethods = MethodChannel('xyz.luan/audioplayers.global');
  const globalEvents = MethodChannel('xyz.luan/audioplayers.global/events');
  final calls = <MethodCall>[];
  final eventChannels = <MethodChannel>[];
  late AudioCache originalCache;

  setUp(() {
    calls.clear();
    eventChannels.clear();
    originalCache = AudioCache.instance;
    AudioCache.instance = _TestAudioCache();
    messenger.setMockMethodCallHandler(globalMethods, (_) async => null);
    messenger.setMockMethodCallHandler(globalEvents, (_) async => null);
    messenger.setMockMethodCallHandler(methods, (call) async {
      calls.add(call);
      final id = (call.arguments as Map)['playerId'] as String;
      if (call.method == 'create') {
        final events = MethodChannel('xyz.luan/audioplayers/events/$id');
        eventChannels.add(events);
        messenger.setMockMethodCallHandler(events, (_) async => null);
      }
      if (call.method == 'setSourceUrl') {
        final delivered = Completer<void>();
        messenger.handlePlatformMessage(
          'xyz.luan/audioplayers/events/$id',
          const StandardMethodCodec().encodeSuccessEnvelope({
            'event': 'audio.onPrepared',
            'value': true,
          }),
          (_) => delivered.complete(),
        );
        await delivered.future;
      }
      if (call.method == 'getCurrentPosition' || call.method == 'getDuration') {
        return 0;
      }
      return null;
    });
  });

  tearDown(() {
    AudioCache.instance = originalCache;
    messenger.setMockMethodCallHandler(methods, null);
    messenger.setMockMethodCallHandler(globalMethods, null);
    messenger.setMockMethodCallHandler(globalEvents, null);
    for (final channel in eventChannels) {
      messenger.setMockMethodCallHandler(channel, null);
    }
  });

  test(
    'real player: one instance, no Android focus, bundled effect paths',
    () async {
      debugDefaultTargetPlatformOverride = TargetPlatform.android;
      addTearDown(() => debugDefaultTargetPlatformOverride = null);
      final backend = AssetEngagementAudioBackend();
      expect(await backend.load(), isTrue);
      expect(calls, isEmpty, reason: 'Loading must not create a player.');
      await backend.play(EngagementCue.correct);
      await backend.play(EngagementCue.reward);
      expect(calls.where((c) => c.method == 'create'), hasLength(1));
      final context = calls.singleWhere((c) => c.method == 'setAudioContext');
      final args = context.arguments as Map;
      expect(args['audioFocus'], AndroidAudioFocus.none.value);
      expect(args['usageType'], AndroidUsageType.game.value);
      expect(
        calls
            .where((c) => c.method == 'setSourceUrl')
            .map((c) => (c.arguments as Map)['url']),
        [
          '/test-only/audio/effects/correct.wav',
          '/test-only/audio/effects/reward.wav',
        ],
      );
      expect(calls.where((c) => c.method == 'resume'), hasLength(2));
      expect(
        calls.any((c) => c.method.toLowerCase().contains('volume')),
        isFalse,
      );
      await backend.dispose();
      expect(calls.where((c) => c.method == 'dispose'), hasLength(1));
    },
  );

  test('late native decoder errors are reported, not thrown', () async {
    final errors = <FlutterErrorDetails>[];
    final original = FlutterError.onError;
    FlutterError.onError = errors.add;
    addTearDown(() => FlutterError.onError = original);
    final settings = AppSettingsController()..setSoundEnabled(true);
    final backend = AssetEngagementAudioBackend();
    await backend.load();
    final audio = EngagementAudioManager(settings, backend: backend);
    audio.play(EngagementCue.completion, isForeground: true);
    for (var i = 0; i < 20 && !calls.any((c) => c.method == 'resume'); i++) {
      await Future<void>.delayed(Duration.zero);
    }
    final id =
        (calls.firstWhere((c) => c.method == 'create').arguments
            as Map)['playerId'];
    final delivered = Completer<void>();
    messenger.handlePlatformMessage(
      'xyz.luan/audioplayers/events/$id',
      const StandardMethodCodec().encodeErrorEnvelope(
        code: 'late-decoder-failure',
        message: 'Test fixture failure after native resume',
      ),
      (_) => delivered.complete(),
    );
    await delivered.future;
    await Future<void>.delayed(Duration.zero);
    expect(errors.single.library, 'Engagement audio');
    expect(errors.single.exception, isA<PlatformException>());
    audio.dispose();
    await Future<void>.delayed(Duration.zero);
    settings.dispose();
  });
}
