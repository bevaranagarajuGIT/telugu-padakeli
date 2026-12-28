// Cuts the Bala Hanuman poses out of their flat cream background.
//
// Usage: dart run tool/cutout_hanuman.dart <outDir> <pose.png>...
//
// Each output is a transparent PNG. All poses share one crop and scale, so the
// character keeps the same size and ground line from one pose to the next.
import 'dart:io';
import 'dart:math' as math;

import 'package:image/image.dart' as img;

const _hardBackground = 34.0; // colour distance treated as pure background
const _softEdge = 70.0; // above this distance a pixel is fully opaque
const _holeBackground = 16.0; // enclosed pockets must be this close to bg
const _minHolePixels = 600;
const _outputHeight = 960;
const _margin = 12;

void main(List<String> args) {
  if (args.length < 2) {
    stderr.writeln('usage: <outDir> <pose.png>...');
    exit(64);
  }
  final outDir = Directory(args.first)..createSync(recursive: true);
  final cutouts = <String, img.Image>{};
  for (final path in args.skip(1)) {
    final source = img.decodePng(File(path).readAsBytesSync())!;
    cutouts[path] = _cutout(source.convert(numChannels: 4));
  }

  // One shared crop box keeps scale and placement identical across poses.
  var left = 1 << 30, top = 1 << 30, right = -1, bottom = -1;
  for (final image in cutouts.values) {
    for (final p in image) {
      if (p.a > 8) {
        left = math.min(left, p.x);
        top = math.min(top, p.y);
        right = math.max(right, p.x);
        bottom = math.max(bottom, p.y);
      }
    }
  }
  left = math.max(0, left - _margin);
  top = math.max(0, top - _margin);
  final first = cutouts.values.first;
  right = math.min(first.width - 1, right + _margin);
  bottom = math.min(first.height - 1, bottom + _margin);
  final cropW = right - left + 1;
  final cropH = bottom - top + 1;
  final outW = (cropW * _outputHeight / cropH).round();
  stdout.writeln(
    'shared crop: ${cropW}x$cropH at ($left,$top) -> '
    '${outW}x$_outputHeight',
  );

  for (final entry in cutouts.entries) {
    final cropped = img.copyCrop(
      entry.value,
      x: left,
      y: top,
      width: cropW,
      height: cropH,
    );
    final resized = img.copyResize(
      cropped,
      width: outW,
      height: _outputHeight,
      interpolation: img.Interpolation.cubic,
    );
    final name = entry.key.split(RegExp(r'[\\/]')).last;
    final out = File('${outDir.path}/$name')
      ..writeAsBytesSync(img.encodePng(resized, level: 9));
    stdout.writeln('${out.path} ${out.lengthSync()} bytes');
  }
}

img.Image _cutout(img.Image source) {
  final w = source.width, h = source.height;
  final bg = _backgroundColour(source);
  double distance(int x, int y) {
    final p = source.getPixel(x, y);
    final dr = p.r - bg[0], dg = p.g - bg[1], db = p.b - bg[2];
    final plain = math.sqrt(dr * dr + dg * dg + db * db);
    // A floor shadow is the background colour scaled darker (same hue), so
    // measure how far the pixel is from the line through black and bg.
    final k =
        (p.r * bg[0] + p.g * bg[1] + p.b * bg[2]) /
        (bg[0] * bg[0] + bg[1] * bg[1] + bg[2] * bg[2]);
    if (k < 0.55 || k > 1.05) return plain;
    final sr = p.r - k * bg[0], sg = p.g - k * bg[1], sb = p.b - k * bg[2];
    final shadow = math.sqrt(sr * sr + sg * sg + sb * sb) * 2.2;
    return math.min(plain, shadow);
  }

  final dist = List<double>.generate(w * h, (i) => distance(i % w, i ~/ w));
  final background = List<bool>.filled(w * h, false);

  // Flood fill from every border pixel through background-coloured pixels.
  final queue = <int>[];
  void seed(int x, int y) {
    final i = y * w + x;
    if (!background[i] && dist[i] < _hardBackground) {
      background[i] = true;
      queue.add(i);
    }
  }

  for (var x = 0; x < w; x++) {
    seed(x, 0);
    seed(x, h - 1);
  }
  for (var y = 0; y < h; y++) {
    seed(0, y);
    seed(w - 1, y);
  }
  for (var q = 0; q < queue.length; q++) {
    final i = queue[q];
    final x = i % w, y = i ~/ w;
    if (x > 0) seed(x - 1, y);
    if (x < w - 1) seed(x + 1, y);
    if (y > 0) seed(x, y - 1);
    if (y < h - 1) seed(x, y + 1);
  }

  // Enclosed pockets (inside the tail curl, between arm and body) are not
  // reachable from the border; remove only large, very background-like ones.
  final visited = List<bool>.from(background);
  for (var start = 0; start < w * h; start++) {
    if (visited[start] || dist[start] >= _holeBackground) continue;
    final region = <int>[start];
    visited[start] = true;
    for (var r = 0; r < region.length; r++) {
      final i = region[r];
      final x = i % w, y = i ~/ w;
      for (final n in [
        if (x > 0) i - 1,
        if (x < w - 1) i + 1,
        if (y > 0) i - w,
        if (y < h - 1) i + w,
      ]) {
        if (!visited[n] && dist[n] < _holeBackground) {
          visited[n] = true;
          region.add(n);
        }
      }
    }
    if (region.length >= _minHolePixels) {
      for (final i in region) {
        background[i] = true;
      }
    }
  }

  final out = img.Image(width: w, height: h, numChannels: 4);
  _peelPaleHalo(source, background, bg, w, h);
  for (var y = 0; y < h; y++) {
    for (var x = 0; x < w; x++) {
      final i = y * w + x;
      final p = source.getPixel(x, y);
      if (background[i]) {
        out.setPixelRgba(x, y, 0, 0, 0, 0);
        continue;
      }
      var alpha = 1.0;
      if (_touchesBackground(background, x, y, w, h)) {
        alpha = ((dist[i] - _hardBackground) / (_softEdge - _hardBackground))
            .clamp(0.15, 1.0);
      }
      // Remove the cream that was mixed into semi-transparent edge pixels.
      int channel(num c, double b) =>
          ((c - (1 - alpha) * b) / alpha).round().clamp(0, 255).toInt();
      out.setPixelRgba(
        x,
        y,
        channel(p.r, bg[0]),
        channel(p.g, bg[1]),
        channel(p.b, bg[2]),
        (alpha * 255).round(),
      );
    }
  }
  return out;
}

/// Contact shadows under the feet are pale, low-chroma cream that is darker or
/// warmer than the background. Peel such pixels inward from the transparent
/// area for a few passes; gold, skin and fur are too saturated to qualify.
void _peelPaleHalo(
  img.Image source,
  List<bool> background,
  List<double> bg,
  int w,
  int h,
) {
  final bgDot = bg[0] * bg[0] + bg[1] * bg[1] + bg[2] * bg[2];
  // Measured: shadow 46-72, skin ~135, fur ~95. After the first passes only
  // the palest cream (wedges trapped by the gada and toes) keeps peeling.
  bool pale(int x, int y, int pass) {
    final p = source.getPixel(x, y);
    final k = (p.r * bg[0] + p.g * bg[1] + p.b * bg[2]) / bgDot;
    final chroma =
        math.max(p.r, math.max(p.g, p.b)) - math.min(p.r, math.min(p.g, p.b));
    if (pass >= 30) return k > 0.78 && k < 1.05 && chroma < 52;
    return k > 0.5 && k < 1.05 && chroma < 75;
  }

  for (var pass = 0; pass < 80; pass++) {
    final peel = <int>[];
    for (var y = 1; y < h - 1; y++) {
      for (var x = 1; x < w - 1; x++) {
        final i = y * w + x;
        if (background[i]) continue;
        final edge =
            background[i - 1] ||
            background[i + 1] ||
            background[i - w] ||
            background[i + w];
        if (edge && pale(x, y, pass)) peel.add(i);
      }
    }
    if (peel.isEmpty) break;
    for (final i in peel) {
      background[i] = true;
    }
  }
}

bool _touchesBackground(List<bool> bg, int x, int y, int w, int h) {
  for (var dy = -2; dy <= 2; dy++) {
    for (var dx = -2; dx <= 2; dx++) {
      final nx = x + dx, ny = y + dy;
      if (nx < 0 || ny < 0 || nx >= w || ny >= h) continue;
      if (bg[ny * w + nx]) return true;
    }
  }
  return false;
}

List<double> _backgroundColour(img.Image source) {
  final rs = <num>[], gs = <num>[], bs = <num>[];
  for (var x = 0; x < source.width; x += 4) {
    for (final y in [0, source.height - 1]) {
      final p = source.getPixel(x, y);
      rs.add(p.r);
      gs.add(p.g);
      bs.add(p.b);
    }
  }
  double median(List<num> v) => (v..sort())[v.length ~/ 2].toDouble();
  return [median(rs), median(gs), median(bs)];
}
