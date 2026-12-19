import 'dart:typed_data';

import 'package:flutter_test/flutter_test.dart';
import 'package:palette_lab/src/core/color/rgb.dart';
import 'package:palette_lab/src/core/extraction/palette_extractor.dart';

/// Builds an RGBA buffer with [count] pixels of each colour.
Uint8List pixels(Map<Rgb, int> counts, {int alpha = 255}) {
  final bytes = BytesBuilder();
  counts.forEach((color, count) {
    for (var i = 0; i < count; i++) {
      bytes.add([color.r, color.g, color.b, alpha]);
    }
  });
  return bytes.toBytes();
}

void main() {
  const extractor = PaletteExtractor();
  const navy = Rgb(11, 37, 69);
  const coral = Rgb(232, 115, 90);
  const cream = Rgb(247, 243, 232);

  test('finds the exact colours of a flat image, most common first', () {
    final result = extractor.extract(
      pixels({coral: 300, navy: 600, cream: 100}),
      count: 3,
    );
    expect(result.map((c) => c.color), [navy, coral, cream]);
    expect(result.map((c) => c.share), [
      closeTo(0.6, 1e-9),
      closeTo(0.3, 1e-9),
      closeTo(0.1, 1e-9),
    ]);
  });

  test('groups slight variations of a colour into one swatch', () {
    final noisy = <Rgb, int>{};
    for (var d = -3; d <= 3; d++) {
      noisy[Rgb(navy.r + 3 + d, navy.g + d, navy.b + d)] = 40;
      noisy[Rgb(coral.r + d, coral.g + d, coral.b + d)] = 40;
    }
    final result = extractor.extract(pixels(noisy), count: 2);
    expect(result, hasLength(2));
    final labs = result.map((c) => c.color.toLab()).toList();
    expect(labs.any((l) => l.distanceTo(navy.toLab()) < 3), isTrue);
    expect(labs.any((l) => l.distanceTo(coral.toLab()) < 3), isTrue);
  });

  test('returns fewer colours when the image has fewer distinct ones', () {
    final result = extractor.extract(pixels({navy: 50, coral: 50}), count: 6);
    expect(result, hasLength(2));
  });

  test('merges colours that would look the same', () {
    final result = extractor.extract(
      pixels({navy: 50, const Rgb(12, 38, 70): 50, coral: 50}),
      count: 3,
    );
    expect(result, hasLength(2));
    expect(result.first.share, closeTo(2 / 3, 1e-9));
  });

  test('ignores transparent pixels', () {
    final bytes = BytesBuilder()
      ..add(pixels({coral: 10}))
      ..add(pixels({navy: 1000}, alpha: 0));
    final result = extractor.extract(bytes.toBytes(), count: 3);
    expect(result.single.color, coral);
    expect(extractor.extract(pixels({navy: 10}, alpha: 10), count: 3), isEmpty);
  });

  test('gives the same answer every time', () {
    final colors = <Rgb, int>{
      for (var i = 0; i < 60; i++)
        Rgb((i * 37) % 256, (i * 91) % 256, (i * 53) % 256): 5 + i,
    };
    final data = pixels(colors);
    final first = extractor
        .extract(data, count: 6)
        .map((c) => c.color)
        .toList();
    final second = extractor
        .extract(data, count: 6)
        .map((c) => c.color)
        .toList();
    expect(first, hasLength(6));
    expect(second, first);
  });
}
