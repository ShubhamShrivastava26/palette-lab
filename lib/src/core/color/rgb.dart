import 'dart:math' as math;

/// An opaque sRGB colour with 8-bit channels.
///
/// This is the app's own colour type, kept free of Flutter so the colour maths,
/// palette extraction and code export stay plain Dart that is quick to test.
final class Rgb {
  const Rgb(this.r, this.g, this.b)
    : assert(r >= 0 && r <= 255),
      assert(g >= 0 && g <= 255),
      assert(b >= 0 && b <= 255);

  /// Builds a colour from a packed `0xRRGGBB` value. Any alpha bits are ignored.
  const Rgb.fromValue(int value)
    : r = (value >> 16) & 0xFF,
      g = (value >> 8) & 0xFF,
      b = value & 0xFF;

  final int r;
  final int g;
  final int b;

  static const black = Rgb(0, 0, 0);
  static const white = Rgb(255, 255, 255);

  /// Reads `#RGB`, `#RRGGBB`, `#RRGGBBAA` or `0xRRGGBB`, with or without the prefix.
  ///
  /// Returns null for anything else. An alpha channel, when present, is dropped,
  /// because a palette colour is always opaque.
  static Rgb? tryParse(String input) {
    var text = input.trim();
    if (text.startsWith('#')) {
      text = text.substring(1);
    } else if (text.toLowerCase().startsWith('0x')) {
      text = text.substring(2);
    }
    if (!RegExp(r'^[0-9a-fA-F]+$').hasMatch(text)) return null;
    switch (text.length) {
      case 3:
        text = text.split('').map((c) => '$c$c').join();
      case 6:
        break;
      case 8:
        text = text.substring(0, 6);
      default:
        return null;
    }
    return Rgb.fromValue(int.parse(text, radix: 16));
  }

  /// The packed `0xRRGGBB` value.
  int get value => (r << 16) | (g << 8) | b;

  /// Upper-case `#RRGGBB`.
  String get hex => '#${value.toRadixString(16).padLeft(6, '0').toUpperCase()}';

  /// Relative luminance as defined by WCAG 2.x, from 0 (black) to 1 (white).
  double get luminance =>
      0.2126 * _linear(r) + 0.7152 * _linear(g) + 0.0722 * _linear(b);

  /// The colour in CIELAB (D65), where straight-line distance roughly matches
  /// how different two colours look. Palette extraction clusters in this space.
  Lab toLab() {
    final lr = _linear(r), lg = _linear(g), lb = _linear(b);
    // sRGB to XYZ, normalised by the D65 white point.
    final x = (0.4124564 * lr + 0.3575761 * lg + 0.1804375 * lb) / 0.95047;
    final y = 0.2126729 * lr + 0.7151522 * lg + 0.0721750 * lb;
    final z = (0.0193339 * lr + 0.1191920 * lg + 0.9503041 * lb) / 1.08883;
    final fx = _labF(x), fy = _labF(y), fz = _labF(z);
    return Lab(116 * fy - 16, 500 * (fx - fy), 200 * (fy - fz));
  }

  /// Hue in degrees (0 to 360), saturation and lightness (0 to 1).
  ({double hue, double saturation, double lightness}) toHsl() {
    final rf = r / 255, gf = g / 255, bf = b / 255;
    final maxC = math.max(rf, math.max(gf, bf));
    final minC = math.min(rf, math.min(gf, bf));
    final lightness = (maxC + minC) / 2;
    final delta = maxC - minC;
    if (delta == 0) return (hue: 0, saturation: 0, lightness: lightness);
    final saturation = delta / (1 - (2 * lightness - 1).abs());
    double hue;
    if (maxC == rf) {
      hue = 60 * (((gf - bf) / delta) % 6);
    } else if (maxC == gf) {
      hue = 60 * ((bf - rf) / delta + 2);
    } else {
      hue = 60 * ((rf - gf) / delta + 4);
    }
    return (
      hue: (hue + 360) % 360,
      saturation: saturation,
      lightness: lightness,
    );
  }

  static double _linear(int channel) {
    final c = channel / 255;
    return c <= 0.04045
        ? c / 12.92
        : math.pow((c + 0.055) / 1.055, 2.4).toDouble();
  }

  static double _labF(double t) {
    const delta = 6 / 29;
    return t > delta * delta * delta
        ? math.pow(t, 1 / 3).toDouble()
        : t / (3 * delta * delta) + 4 / 29;
  }

  @override
  bool operator ==(Object other) => other is Rgb && other.value == value;

  @override
  int get hashCode => value.hashCode;

  @override
  String toString() => 'Rgb($hex)';
}

/// A colour in CIELAB space.
final class Lab {
  const Lab(this.l, this.a, this.b);

  final double l;
  final double a;
  final double b;

  /// Squared CIE76 distance. Cheaper than [distanceTo] when only comparing.
  double distanceSquaredTo(Lab other) {
    final dl = l - other.l, da = a - other.a, db = b - other.b;
    return dl * dl + da * da + db * db;
  }

  /// CIE76 colour difference. About 2.3 is the smallest difference most people notice.
  double distanceTo(Lab other) => math.sqrt(distanceSquaredTo(other));

  /// Back to sRGB, clamping colours that fall outside the sRGB gamut.
  Rgb toRgb() {
    final fy = (l + 16) / 116;
    final fx = fy + a / 500;
    final fz = fy - b / 200;
    final x = _inverseF(fx) * 0.95047;
    final y = _inverseF(fy);
    final z = _inverseF(fz) * 1.08883;
    final lr = 3.2404542 * x - 1.5371385 * y - 0.4985314 * z;
    final lg = -0.9692660 * x + 1.8760108 * y + 0.0415560 * z;
    final lb = 0.0556434 * x - 0.2040259 * y + 1.0572252 * z;
    return Rgb(_encode(lr), _encode(lg), _encode(lb));
  }

  static double _inverseF(double t) {
    const delta = 6 / 29;
    return t > delta ? t * t * t : 3 * delta * delta * (t - 4 / 29);
  }

  static int _encode(double linear) {
    final c = linear <= 0.0031308
        ? 12.92 * linear
        : 1.055 * math.pow(linear, 1 / 2.4) - 0.055;
    return (c * 255).round().clamp(0, 255);
  }

  @override
  String toString() =>
      'Lab(${l.toStringAsFixed(1)}, ${a.toStringAsFixed(1)}, ${b.toStringAsFixed(1)})';
}
