import 'package:flutter_test/flutter_test.dart';
import 'package:palette_lab/src/core/color/contrast.dart';
import 'package:palette_lab/src/core/color/rgb.dart';

void main() {
  test('black on white is 21:1 and a colour on itself is 1:1', () {
    expect(contrastRatio(Rgb.black, Rgb.white), closeTo(21, 1e-9));
    expect(contrastRatio(Rgb.white, Rgb.black), closeTo(21, 1e-9));
    expect(contrastRatio(const Rgb(80, 120, 200), const Rgb(80, 120, 200)), 1);
  });

  test('matches published WCAG values', () {
    // #767676 is the lightest grey that passes AA on white.
    expect(
      contrastRatio(Rgb.fromValue(0x767676), Rgb.white),
      closeTo(4.54, 0.01),
    );
    expect(
      contrastRatio(Rgb.fromValue(0x777777), Rgb.white),
      closeTo(4.48, 0.01),
    );
  });

  test('ratings follow the WCAG thresholds', () {
    expect(ContrastRating.forRatio(7), ContrastRating.aaa);
    expect(ContrastRating.forRatio(6.99), ContrastRating.aa);
    expect(ContrastRating.forRatio(4.5), ContrastRating.aa);
    expect(ContrastRating.forRatio(4.49), ContrastRating.aaLarge);
    expect(ContrastRating.forRatio(3), ContrastRating.aaLarge);
    expect(ContrastRating.forRatio(2.99), ContrastRating.fail);
    expect(ContrastRating.aa.passesBodyText, isTrue);
    expect(ContrastRating.aaLarge.passesBodyText, isFalse);
  });

  test('readableOn picks black on light colours and white on dark ones', () {
    expect(readableOn(Rgb.fromValue(0xFCD581)), Rgb.black);
    expect(readableOn(Rgb.fromValue(0x0B2545)), Rgb.white);
  });

  test('allPairs lists each pair once, darker colour as text, best first', () {
    final colors = [Rgb.white, Rgb.fromValue(0x767676), Rgb.black, Rgb.white];
    final pairs = allPairs(colors);
    expect(pairs, hasLength(3));
    expect(pairs.first.foreground, Rgb.black);
    expect(pairs.first.background, Rgb.white);
    expect(pairs.first.ratioLabel, '21:1');
    for (var i = 1; i < pairs.length; i++) {
      expect(pairs[i - 1].ratio, greaterThanOrEqualTo(pairs[i].ratio));
    }
    for (final pair in pairs) {
      expect(
        pair.foreground.luminance,
        lessThanOrEqualTo(pair.background.luminance),
      );
    }
  });
}
