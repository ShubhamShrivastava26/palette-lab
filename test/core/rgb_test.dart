import 'package:flutter_test/flutter_test.dart';
import 'package:palette_lab/src/core/color/rgb.dart';

void main() {
  group('Rgb.tryParse', () {
    test('reads six-digit hex with or without a hash', () {
      expect(Rgb.tryParse('#1A2B3C'), const Rgb(0x1A, 0x2B, 0x3C));
      expect(Rgb.tryParse('1a2b3c'), const Rgb(0x1A, 0x2B, 0x3C));
    });

    test('reads shorthand, 0x and eight-digit forms', () {
      expect(Rgb.tryParse('#fa0'), const Rgb(0xFF, 0xAA, 0x00));
      expect(Rgb.tryParse('0xFF8800'), const Rgb(0xFF, 0x88, 0x00));
      expect(Rgb.tryParse('#11223380'), const Rgb(0x11, 0x22, 0x33));
    });

    test('rejects anything that is not a colour', () {
      for (final input in [
        '',
        '#',
        '#12',
        '#12345',
        'zzzzzz',
        '#1234567',
        'blue',
      ]) {
        expect(Rgb.tryParse(input), isNull, reason: input);
      }
    });
  });

  test('hex round-trips through tryParse', () {
    const color = Rgb(3, 141, 255);
    expect(color.hex, '#038DFF');
    expect(Rgb.tryParse(color.hex), color);
  });

  test('luminance runs from black to white', () {
    expect(Rgb.black.luminance, 0);
    expect(Rgb.white.luminance, closeTo(1, 1e-9));
    expect(const Rgb(255, 0, 0).luminance, closeTo(0.2126, 1e-4));
  });

  group('Lab', () {
    test('white and black sit at the ends of the lightness axis', () {
      final white = Rgb.white.toLab();
      expect(white.l, closeTo(100, 0.01));
      expect(white.a, closeTo(0, 0.01));
      expect(white.b, closeTo(0, 0.01));
      expect(Rgb.black.toLab().l, closeTo(0, 0.01));
    });

    test('converts back to the same sRGB colour', () {
      for (final value in [
        0xC8475B,
        0x0B2545,
        0x8FB66B,
        0x777777,
        0xFFFFFF,
        0x000000,
      ]) {
        final color = Rgb.fromValue(value);
        expect(color.toLab().toRgb(), color, reason: color.hex);
      }
    });

    test('distance is zero for the same colour and large for opposites', () {
      final red = const Rgb(255, 0, 0).toLab();
      expect(red.distanceTo(red), 0);
      expect(
        Rgb.black.toLab().distanceTo(Rgb.white.toLab()),
        closeTo(100, 0.01),
      );
    });
  });

  test('toHsl gives hue, saturation and lightness', () {
    final blue = const Rgb(0, 0, 255).toHsl();
    expect(blue.hue, closeTo(240, 0.01));
    expect(blue.saturation, closeTo(1, 0.01));
    expect(blue.lightness, closeTo(0.5, 0.01));
    expect(const Rgb(128, 128, 128).toHsl().saturation, 0);
  });
}
