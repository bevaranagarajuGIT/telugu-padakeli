import 'dart:io';
import 'dart:math' as math;
import 'dart:ui' as ui;

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:image/image.dart' as img;
import 'package:telugu_padakeli/widgets/bal_hanuman_character.dart';
import 'package:telugu_padakeli/widgets/engagement_motion.dart';

class _MissingBundle extends CachingAssetBundle {
  @override
  Future<ByteData> load(String key) async => throw FlutterError('missing $key');
}

void main() {
  test('separate arm, head, tail and gada poses move and settle', () {
    final entrance = BalHanumanPose.at(0);
    final moving = BalHanumanPose.at(0.85 / 3.5);
    final end = BalHanumanPose.at(1);
    expect(entrance.scale, 0.88);
    expect(entrance.rise, 24);
    expect(entrance.armRaise, 0);
    expect(moving.armRaise, greaterThan(0));
    expect(moving.headTilt.abs(), greaterThan(0.01));
    expect(moving.tailSwing.abs(), greaterThan(0.05));
    expect(moving.gadaTilt.abs(), greaterThan(0.05));
    expect(end.scale, 1);
    expect(end.rise, 0);
    expect(end.armRaise, 1.9);
    expect(end.headTilt, closeTo(0, 1e-10));
    expect(end.tailSwing, closeTo(0, 1e-10));
    expect(end.gadaTilt, closeTo(0, 1e-10));
    expect(end.handWave, closeTo(0, 1e-10));
    final settled = BalHanumanPose.at(2.6 / 3.5);
    expect(settled.armRaise, end.armRaise);
    expect(settled.headTilt, end.headTilt);
    expect(settled.tailSwing, end.tailSwing);
  });

  test('wrist wave and gentle blink have independent finite timing', () {
    final waving = BalHanumanPose.at(1.2 / 3.5);
    final blinking = BalHanumanPose.at(1.07 / 3.5);
    expect(waving.armRaise, 1.9);
    expect(waving.handWave.abs(), greaterThan(0.05));
    expect(blinking.eyeOpen, closeTo(0.1, 1e-10));
    expect(BalHanumanPose.at(0).eyeOpen, 1);
    expect(BalHanumanPose.at(1).eyeOpen, closeTo(1, 1e-10));
  });

  test('original vector painting handles zero, small and large canvases', () {
    for (final size in [
      Size.zero,
      const Size(180, 200),
      const Size(280, 320),
      const Size(840, 960),
    ]) {
      final recorder = ui.PictureRecorder();
      final painter = BalHanumanPainter(const AlwaysStoppedAnimation(0.35));
      painter.paint(Canvas(recorder), size);
      recorder.endRecording().dispose();
      expect(
        painter.shouldRepaint(BalHanumanPainter(painter.progress)),
        isFalse,
      );
    }
  });

  testWidgets(
    'reduced motion shows the settled, accessible celebrate artwork',
    (tester) async {
      final semantics = tester.ensureSemantics();
      try {
        await tester.pumpWidget(
          MaterialApp(
            home: MediaQuery(
              data: const MediaQueryData(disableAnimations: true),
              child: Scaffold(
                body: SizedBox(
                  width: 180,
                  height: 200,
                  child: EngagementTimeline(
                    duration: const Duration(milliseconds: 3500),
                    builder: (_, progress) =>
                        BalHanumanCharacter(progress: progress),
                  ),
                ),
              ),
            ),
          ),
        );
        final painter = tester.widget<BalHanumanArtwork>(
          find.byKey(const ValueKey('bal-hanuman-character')),
        );
        expect(painter.progress.value, 1);
        expect(painter.pose.armRaise, 1.9);
        expect(
          find.bySemanticsLabel(
            'చిన్న హనుమంతుడు చిరునవ్వుతో చేయి ఊపుతూ అభినందిస్తున్నాడు',
          ),
          findsOneWidget,
        );
        final image = tester.widget<Image>(find.byType(Image));
        expect(
          (image.image as AssetImage).assetName,
          'assets/artwork/kids/bala-hanuman-celebrate.webp',
        );
        expect(tester.binding.transientCallbackCount, 0);
        expect(tester.takeException(), isNull);
      } finally {
        semantics.dispose();
      }
    },
  );

  group('rendered artwork', () {
    test('every gesture has its own packaged transparent pose', () {
      final pubspec = File('pubspec.yaml').readAsStringSync();
      final assets = {
        for (final gesture in BalHanumanGesture.values)
          BalHanumanArtwork.assetFor(gesture),
      };
      expect(assets, hasLength(BalHanumanGesture.values.length));
      for (final asset in assets) {
        expect(
          pubspec,
          contains('- ${asset.substring(0, asset.lastIndexOf('/') + 1)}'),
        );
        final decoded = img.decodeWebP(File(asset).readAsBytesSync())!;
        expect(decoded.hasAlpha, isTrue, reason: asset);
        expect(decoded.height, greaterThanOrEqualTo(960), reason: asset);
        expect(decoded.getPixel(0, 0).a, 0, reason: '$asset corner');
        expect(
          decoded.getPixel(decoded.width ~/ 2, decoded.height ~/ 3).a,
          255,
          reason: '$asset body',
        );
      }
    });

    testWidgets('answer popup shows the pose that matches each gesture', (
      tester,
    ) async {
      for (final (index, gesture) in [
        (0, BalHanumanGesture.wave),
        (1, BalHanumanGesture.clap),
      ]) {
        await tester.pumpWidget(
          MaterialApp(
            home: AnswerCharacterCelebration(
              key: ValueKey(index),
              answerIndex: index,
              child: const SizedBox(),
            ),
          ),
        );
        await tester.pump(const Duration(milliseconds: 250));
        final image = tester.widget<Image>(
          find.descendant(
            of: find.byKey(const ValueKey('answer-hanuman-artwork')),
            matching: find.byType(Image),
          ),
        );
        expect(
          (image.image as AssetImage).assetName,
          BalHanumanArtwork.assetFor(gesture),
        );
        await tester.pumpAndSettle();
      }
    });

    testWidgets('pose timeline moves the artwork and settles at rest', (
      tester,
    ) async {
      final animation = AnimationController(vsync: const TestVSync());
      addTearDown(animation.dispose);
      await tester.pumpWidget(
        MaterialApp(
          home: Center(
            child: SizedBox(
              width: 280,
              height: 320,
              child: BalHanumanArtwork(
                progress: animation,
                gesture: BalHanumanGesture.wave,
              ),
            ),
          ),
        ),
      );
      Matrix4 transform() => tester
          .widget<Transform>(
            find
                .descendant(
                  of: find.byType(BalHanumanArtwork),
                  matching: find.byType(Transform),
                )
                .first,
          )
          .transform;
      final start = transform().getTranslation().y;
      expect(start, closeTo(24, 1e-6));
      animation.value = 1;
      await tester.pump();
      expect(transform().getTranslation().y, closeTo(0, 1e-6));
    });

    testWidgets('missing artwork falls back to the original vector painter', (
      tester,
    ) async {
      await tester.pumpWidget(
        DefaultAssetBundle(
          bundle: _MissingBundle(),
          child: const MaterialApp(
            home: SizedBox(
              width: 280,
              height: 320,
              child: BalHanumanArtwork(
                progress: AlwaysStoppedAnimation(1),
                gesture: BalHanumanGesture.clap,
              ),
            ),
          ),
        ),
      );
      await tester.runAsync(
        () => Future<void>.delayed(const Duration(milliseconds: 50)),
      );
      await tester.pump();
      final fallback = tester.widget<CustomPaint>(
        find.descendant(
          of: find.byType(BalHanumanArtwork),
          matching: find.byWidgetPredicate(
            (widget) =>
                widget is CustomPaint && widget.painter is BalHanumanPainter,
          ),
        ),
      );
      expect(
        (fallback.painter! as BalHanumanPainter).gesture,
        BalHanumanGesture.clap,
      );
      expect(tester.takeException(), isNull);
    });
  });

  group('correct-answer gestures', () {
    test('celebrate keeps the level-completion timeline unchanged', () {
      for (final t in [0.0, 0.2, 0.35, 0.7, 1.0]) {
        final celebrate = BalHanumanPose.answer(t, BalHanumanGesture.celebrate);
        final original = BalHanumanPose.at(t);
        expect(celebrate.armRaise, original.armRaise);
        expect(celebrate.handWave, original.handWave);
        expect(celebrate.eyeOpen, original.eyeOpen);
        expect(celebrate.clapping, isFalse);
      }
    });

    test('wave raises the arm and waves within the 900 ms popup', () {
      final start = BalHanumanPose.answer(0, BalHanumanGesture.wave);
      expect(start.scale, 0.88);
      expect(start.armRaise, 0);
      final raised = BalHanumanPose.answer(0.3, BalHanumanGesture.wave);
      expect(raised.armRaise, closeTo(1.9, 1e-5));
      final waves = [
        for (var t = 0.3; t <= 0.85; t += 0.01)
          BalHanumanPose.answer(t, BalHanumanGesture.wave).handWave,
      ];
      expect(waves.reduce(math.max), greaterThan(0.15));
      expect(waves.reduce(math.min), lessThan(-0.15));
      final end = BalHanumanPose.answer(1, BalHanumanGesture.wave);
      expect(end.scale, 1);
      expect(end.rise, 0);
      expect(end.handWave, closeTo(0, 1e-10));
      expect(end.clapping, isFalse);
    });

    test('clap brings the palms together three times then opens them', () {
      var touches = 0;
      var wasOpen = true;
      for (var t = 0.0; t <= 1.0; t += 0.005) {
        final pose = BalHanumanPose.answer(t, BalHanumanGesture.clap);
        expect(pose.clapping, isTrue);
        expect(pose.armRaise, 0);
        if (wasOpen && pose.clapGap < 0.05) {
          touches++;
          wasOpen = false;
        } else if (pose.clapGap > 0.5) {
          wasOpen = true;
        }
      }
      expect(touches, 3);
      expect(BalHanumanPose.answer(0, BalHanumanGesture.clap).clapGap, 1);
      final end = BalHanumanPose.answer(1, BalHanumanGesture.clap);
      expect(end.clapGap, closeTo(1, 1e-10));
      expect(end.scale, 1);
      expect(end.rise, closeTo(0, 1e-10));
    });

    test('clap draws different pixels from wave and repaints on change', () {
      Future<Uint8List> pixels(BalHanumanGesture gesture) async {
        final recorder = ui.PictureRecorder();
        BalHanumanPainter(
          const AlwaysStoppedAnimation(0.35),
          gesture: gesture,
        ).paint(Canvas(recorder), const Size(280, 320));
        final image = await recorder.endRecording().toImage(280, 320);
        final data = await image.toByteData();
        image.dispose();
        return data!.buffer.asUint8List();
      }

      return Future.wait([
        pixels(BalHanumanGesture.wave),
        pixels(BalHanumanGesture.clap),
      ]).then((both) {
        expect(both[0], isNot(equals(both[1])));
        const progress = AlwaysStoppedAnimation(0.35);
        expect(
          BalHanumanPainter(
            progress,
            gesture: BalHanumanGesture.clap,
          ).shouldRepaint(BalHanumanPainter(progress)),
          isTrue,
        );
      });
    });
  });

  test('retired Hanuman sprite sheets are neither referenced nor packaged', () {
    for (final file in Directory('lib').listSync(recursive: true)) {
      if (file is File && file.path.endsWith('.dart')) {
        expect(
          file.readAsStringSync(),
          isNot(contains('hanuman-answer')),
          reason: file.path,
        );
      }
    }
    final pubspec = File('pubspec.yaml').readAsStringSync();
    final declared = RegExp(
      r'^\s+- (assets/\S+)$',
      multiLine: true,
    ).allMatches(pubspec).map((match) => match.group(1)!).toList();
    expect(declared, isNot(contains(startsWith('assets/artwork/retired'))));
    for (final entry in declared.where((entry) => entry.endsWith('/'))) {
      final names = Directory(
        entry,
      ).listSync().map((file) => file.uri.pathSegments.last).toList();
      expect(names, isNot(contains(startsWith('hanuman-answer'))));
    }
  });
}
