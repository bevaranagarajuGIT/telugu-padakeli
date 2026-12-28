// Regenerates assets/audio/effects/*.wav from tool/effect_synthesis.dart.
//
// Usage: dart run tool/generate_effect_sounds.dart
import 'dart:io';

import 'effect_synthesis.dart';

void main() {
  final directory = Directory('assets/audio/effects')
    ..createSync(recursive: true);
  for (final recipe in effectRecipes) {
    final file = File('${directory.path}/${recipe.name}.wav');
    final bytes = renderEffect(recipe);
    file.writeAsBytesSync(bytes, flush: true);
    stdout.writeln('${file.path}: ${bytes.length} bytes, ${recipe.seconds} s');
  }
}
