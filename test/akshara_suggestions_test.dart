import 'dart:math';

import 'package:flutter_test/flutter_test.dart';
import 'package:telugu_padakeli/models/akshara_suggestions.dart';
import 'package:telugu_padakeli/models/telugu_akshara.dart';

void main() {
  test('look-alikes mix vowel signs and the paired consonant', () {
    expect(
      AksharaSuggestions.lookAlikes('క'),
      containsAll(<String>['కా', 'కి', 'ఖ']),
    );
    expect(AksharaSuggestions.lookAlikes('ఆ'), contains('అ'));
    expect(AksharaSuggestions.lookAlikes('లం'), contains('ల'));
    for (final akshara in ['క', 'కా', 'త్ర', 'న్', 'ఆ', 'లం', 'శ్రీ']) {
      for (final alike in AksharaSuggestions.lookAlikes(akshara)) {
        expect(TeluguAkshara.split(alike), hasLength(1), reason: alike);
        expect(TeluguAkshara.equivalent(alike, akshara), isFalse);
      }
    }
  });

  test('choices always include the answer, without duplicates', () {
    for (var seed = 0; seed < 20; seed++) {
      final choices = AksharaSuggestions.choices(
        answer: 'థ',
        puzzleAksharas: const ['క', 'థ', 'లం'],
        random: Random(seed),
      );
      expect(choices, contains('థ'));
      expect(choices.length, inInclusiveRange(2, 6));
      expect(choices.toSet(), hasLength(choices.length));
    }
  });

  test('the full list is shuffled once and never in answer order', () {
    const authored = ['క', 'థ', 'లం'];
    final once = AksharaSuggestions.shuffledOnce(authored, 'puzzle-1');
    expect(once.toSet(), authored.toSet());
    expect(once, isNot(authored));
    expect(AksharaSuggestions.shuffledOnce(authored, 'puzzle-1'), once);
  });
}
