import 'package:flutter_test/flutter_test.dart';
import 'package:palette_lab/src/core/color/color_names.dart';
import 'package:palette_lab/src/core/color/rgb.dart';

void main() {
  test('describes colours by hue and lightness', () {
    expect(ColorNames.describe(const Rgb(0, 128, 128)), 'deep teal');
    expect(ColorNames.describe(const Rgb(230, 60, 60)), 'red');
    expect(ColorNames.describe(Rgb.fromValue(0x0B2545)), 'deep blue');
    expect(ColorNames.describe(Rgb.fromValue(0xFCD581)), 'light amber');
    expect(ColorNames.describe(Rgb.white), 'paper');
    expect(ColorNames.describe(Rgb.black), 'ink');
  });

  test('numbers duplicate names so every colour is unique', () {
    final names = ColorNames.describeAll([
      const Rgb(230, 60, 60),
      Rgb.fromValue(0x0B2545),
      const Rgb(225, 55, 58),
    ]);
    expect(names, ['red 1', 'deep blue', 'red 2']);
  });

  test('builds code-safe identifiers', () {
    expect(ColorNames.identifier('deep teal'), 'deepTeal');
    expect(ColorNames.identifier('red 2'), 'red2');
    expect(ColorNames.identifier('3 moons'), 'c3Moons');
    expect(ColorNames.identifier('!!!'), 'color');
    expect(ColorNames.typeName('Sunset glow'), 'SunsetGlowPalette');
    expect(ColorNames.typeName('Brand palette'), 'BrandPalette');
    expect(ColorNames.kebab('Deep Teal 2'), 'deep-teal-2');
  });
}
