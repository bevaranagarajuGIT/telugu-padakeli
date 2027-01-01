import 'package:flutter/material.dart';
import 'package:flutter/semantics.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:provider/provider.dart';
import 'package:telugu_padakeli/core/app_settings_controller.dart';
import 'package:telugu_padakeli/core/app_theme.dart';
import 'package:telugu_padakeli/features/culture/culture_content.dart';
import 'package:telugu_padakeli/features/culture/culture_screen.dart';
import 'package:telugu_padakeli/screens/home_screen.dart';

Future<void> mount(WidgetTester tester, Widget screen) async {
  tester.view.physicalSize = const Size(390, 844);
  tester.view.devicePixelRatio = 1;
  addTearDown(tester.view.reset);
  await tester.pumpWidget(
    ChangeNotifierProvider(
      create: (_) => AppSettingsController(),
      child: MaterialApp(theme: AppTheme.light(1), home: screen),
    ),
  );
  await tester.pumpAndSettle();
}

void main() {
  testWidgets(
    'Home shortcuts expose named buttons with accessible activation',
    (tester) async {
      final semantics = tester.ensureSemantics();
      final opened = <String>[];
      await mount(
        tester,
        HomeScreen(
          onClassic: () {},
          onLearn: () {},
          onSettings: () {},
          onProgress: () => opened.add('progress'),
          onDaily: () => opened.add('daily'),
          onRiddles: () => opened.add('riddles'),
        ),
      );
      for (final (id, telugu, english) in [
        ('riddles', 'పొడుపు కథలు', 'Telugu Riddles'),
        ('daily', 'నేటి పదకేళి', 'Daily Puzzle'),
        ('progress', 'నా పురోగతి', 'My Progress'),
      ]) {
        final card = find.byKey(ValueKey('home-$id'));
        await tester.ensureVisible(card);
        await tester.pumpAndSettle();
        final node = tester.getSemantics(card);
        final data = node.getSemanticsData();
        expect(data.flagsCollection.isButton, isTrue, reason: id);
        expect(data.label, contains(telugu));
        expect(data.label, contains(english));
        expect(data.hasAction(SemanticsAction.tap), isTrue);
        node.owner!.performAction(node.id, SemanticsAction.tap);
        await tester.pumpAndSettle();
        expect(opened.where((value) => value == id), hasLength(1));
      }
      semantics.dispose();
      await tester.pumpWidget(const SizedBox.shrink());
    },
  );

  for (final topic in CultureTopic.values) {
    testWidgets('Culture ${topic.name} exposes an accessible category button', (
      tester,
    ) async {
      final semantics = tester.ensureSemantics();
      await mount(tester, const CultureScreen());
      final card = find.byKey(ValueKey('culture-topic-${topic.name}'));
      await tester.ensureVisible(card);
      await tester.pumpAndSettle();
      final node = tester.getSemantics(card);
      final data = node.getSemanticsData();
      expect(data.flagsCollection.isButton, isTrue);
      expect(data.label, contains(topic.telugu));
      expect(data.label, contains(topic.english));
      expect(data.hasAction(SemanticsAction.tap), isTrue);
      node.owner!.performAction(node.id, SemanticsAction.tap);
      await tester.pumpAndSettle();
      expect(
        tester
            .widget<Text>(find.byKey(const ValueKey('culture-current-name')))
            .data,
        topic.entries.first.telugu,
      );
      semantics.dispose();
      await tester.pumpWidget(const SizedBox.shrink());
    });
  }
}
