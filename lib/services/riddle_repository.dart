import 'dart:convert';

import 'package:flutter/services.dart';

import '../models/riddle.dart';

abstract interface class RiddleRepository {
  Future<List<Riddle>> load();
}

class LocalRiddleRepository implements RiddleRepository {
  const LocalRiddleRepository();

  @override
  Future<List<Riddle>> load() async {
    final decoded = jsonDecode(
      await rootBundle.loadString('assets/data/riddles.json'),
    );
    if (decoded is! Map<String, dynamic> ||
        decoded['version'] != 1 ||
        decoded['riddles'] is! List) {
      throw const FormatException('Unsupported riddle collection.');
    }
    final riddles = <Riddle>[];
    final ids = <String>{};
    for (final entry in decoded['riddles'] as List) {
      if (entry is! Map<String, dynamic>) {
        throw const FormatException('Invalid riddle entry.');
      }
      final riddle = Riddle.fromJson(entry);
      if (!ids.add(riddle.id)) {
        throw FormatException('Duplicate riddle: ${riddle.id}.');
      }
      riddles.add(riddle);
    }
    if (riddles.isEmpty) {
      throw const FormatException('The riddle collection is empty.');
    }
    final english = await _loadEnglish();
    return List.unmodifiable([
      for (final riddle in riddles) riddle.withEnglish(english(riddle)),
    ]);
  }

  /// English Helper translations are optional: a missing or malformed file
  /// leaves the Telugu riddles playable without English.
  Future<RiddleEnglish? Function(Riddle)> _loadEnglish() async {
    try {
      final decoded = jsonDecode(
        await rootBundle.loadString('assets/data/riddles_en.json'),
      );
      if (decoded is! Map<String, dynamic> || decoded['version'] != 1) {
        return (_) => null;
      }
      final entries = decoded['riddles'] as Map<String, dynamic>;
      final words = (decoded['words'] as Map<String, dynamic>)
          .cast<String, String>();
      return (riddle) {
        final entry = entries[riddle.id];
        if (entry is! Map<String, dynamic>) return null;
        final text = [entry['question'], entry['hint'], entry['explanation']];
        if (text.any((value) => value is! String || value.trim().isEmpty)) {
          return null;
        }
        return RiddleEnglish(
          question: text[0] as String,
          hint: text[1] as String,
          explanation: text[2] as String,
          words: {
            for (final choice in riddle.choices)
              if (words[choice] != null) choice: words[choice]!,
          },
        );
      };
    } on Object {
      return (_) => null;
    }
  }
}
