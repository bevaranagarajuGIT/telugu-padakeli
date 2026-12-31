import 'dart:math';

import 'telugu_akshara.dart';

/// Builds small, child-friendly letter choices for a crossword box: the right
/// akshara mixed with look-alikes so the answer is not simply given away.
abstract final class AksharaSuggestions {
  static const _signs = ['', 'ా', 'ి', 'ీ', 'ు', 'ూ', 'ె', 'ే', 'ొ', 'ో'];

  // Consonants children commonly confuse, by shape or by aspiration.
  static const _pairs = {
    'క': 'ఖ', 'ఖ': 'క', 'గ': 'ఘ', 'ఘ': 'గ', 'చ': 'ఛ', 'ఛ': 'చ', //
    'జ': 'ఝ', 'ఝ': 'జ', 'ట': 'ఠ', 'ఠ': 'ట', 'డ': 'ఢ', 'ఢ': 'డ', //
    'త': 'థ', 'థ': 'త', 'ద': 'ధ', 'ధ': 'ద', 'ప': 'ఫ', 'ఫ': 'ప', //
    'బ': 'భ', 'భ': 'బ', 'న': 'ణ', 'ణ': 'న', 'ల': 'ళ', 'ళ': 'ల', //
    'శ': 'ష', 'ష': 'శ', 'స': 'శ', 'మ': 'వ', 'వ': 'మ', 'య': 'మ', //
    'హ': 'వ',
  };

  static const _vowelPairs = {
    'అ': 'ఆ', 'ఆ': 'అ', 'ఇ': 'ఈ', 'ఈ': 'ఇ', 'ఉ': 'ఊ', 'ఊ': 'ఉ', //
    'ఎ': 'ఏ', 'ఏ': 'ఎ', 'ఒ': 'ఓ', 'ఓ': 'ఒ', 'ఐ': 'ఎ', 'ఔ': 'ఓ',
  };

  static bool _isSign(int c) =>
      (c >= 0x0c3e && c <= 0x0c44) ||
      (c >= 0x0c46 && c <= 0x0c48) ||
      (c >= 0x0c4a && c <= 0x0c4c);

  /// Aksharas that look or sound close to [akshara], most confusable first.
  static List<String> lookAlikes(String akshara) {
    final normalized = TeluguAkshara.normalize(akshara);
    final runes = normalized.runes.toList();
    if (runes.isEmpty) return const [];
    var suffix = '';
    if (runes.last >= 0x0c00 && runes.last <= 0x0c04) {
      suffix = String.fromCharCode(runes.removeLast());
    }
    if (runes.isEmpty) return const [];
    final first = String.fromCharCode(runes.first);
    final results = <String>[];
    void add(String candidate) {
      if (candidate.isEmpty ||
          TeluguAkshara.equivalent(candidate, normalized) ||
          results.contains(candidate)) {
        return;
      }
      try {
        if (TeluguAkshara.split(candidate).length == 1) results.add(candidate);
      } on FormatException {
        // Skip combinations that are not a single valid akshara.
      }
    }

    if (_vowelPairs.containsKey(first) && runes.length == 1) {
      add('${_vowelPairs[first]}$suffix');
      add(first);
      for (final vowel in _vowelPairs.keys) {
        add('$vowel$suffix');
      }
      return results;
    }
    if (runes.last == 0x0c4d) {
      // A final half letter such as న్: offer the full consonant instead.
      add(String.fromCharCodes(runes.sublist(0, runes.length - 1)));
      return results;
    }
    var sign = '';
    if (_isSign(runes.last)) sign = String.fromCharCode(runes.removeLast());
    final body = String.fromCharCodes(runes);
    final pair = _pairs[first];
    final ordered = [
      for (final other in _signs)
        if (other != sign) other,
    ];
    // Two vowel-sign variants, the paired consonant, then the rest.
    for (final other in ordered.take(2)) {
      add('$body$other$suffix');
    }
    if (pair != null && runes.length == 1) add('$pair$sign$suffix');
    if (suffix.isNotEmpty) add('$body$sign');
    for (final other in ordered.skip(2)) {
      add('$body$other$suffix');
    }
    if (pair != null && runes.length == 1) {
      for (final other in ordered) {
        add('$pair$other$suffix');
      }
    }
    return results;
  }

  /// Up to [count] choices containing [answer], in a random order.
  static List<String> choices({
    required String answer,
    required Iterable<String> puzzleAksharas,
    required Random random,
    int count = 6,
  }) {
    final correct = TeluguAkshara.normalize(answer);
    final alikes = lookAlikes(correct);
    final others = [
      for (final akshara in puzzleAksharas)
        if (!TeluguAkshara.equivalent(akshara, correct))
          TeluguAkshara.normalize(akshara),
    ]..shuffle(random);
    final picked = <String>[correct];
    void take(Iterable<String> source, int limit) {
      for (final akshara in source) {
        if (picked.length >= count || limit <= 0) return;
        if (picked.any((p) => TeluguAkshara.equivalent(p, akshara))) continue;
        picked.add(akshara);
        limit--;
      }
    }

    take(alikes, 3);
    take(others, 2);
    take(alikes, count);
    take(others, count);
    return picked..shuffle(random);
  }

  /// A stable, puzzle-specific order that never matches the answer order.
  static List<String> shuffledOnce(List<String> aksharas, String seed) {
    var hash = 17;
    for (final unit in seed.codeUnits) {
      hash = (hash * 31 + unit) & 0x7fffffff;
    }
    final shuffled = [...aksharas]..shuffle(Random(hash));
    if (shuffled.length > 1 && _sameOrder(shuffled, aksharas)) {
      shuffled.add(shuffled.removeAt(0));
    }
    return shuffled;
  }

  static bool _sameOrder(List<String> a, List<String> b) {
    for (var i = 0; i < a.length; i++) {
      if (a[i] != b[i]) return false;
    }
    return true;
  }
}
