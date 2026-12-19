import '../core/color/rgb.dart';
import 'palette.dart';

/// Hand-picked palettes shown on the home screen, so the app has something to
/// explore before the first photo is picked.
final samplePalettes = <Palette>[
  _sample('sample-sunset', 'Sunset', const [
    0x2B1B3D,
    0x6B2D5C,
    0xC8475B,
    0xF08A4B,
    0xFCD581,
  ]),
  _sample('sample-fjord', 'Fjord', const [
    0x0B2545,
    0x13315C,
    0x5B8DB8,
    0x8DA9C4,
    0xEEF4ED,
  ]),
  _sample('sample-matcha', 'Matcha', const [
    0x1F2D1B,
    0x4A6B3A,
    0x8FB66B,
    0xD8E4BC,
    0xF7F3E8,
  ]),
  _sample('sample-terracotta', 'Terracotta', const [
    0x3D2622,
    0x9C4A2F,
    0xD9825B,
    0xE8C9A9,
    0xF5EDE3,
  ]),
];

Palette _sample(String id, String name, List<int> values) => Palette(
  id: id,
  name: name,
  colors: [for (final value in values) Rgb.fromValue(value)],
  createdAt: DateTime.utc(2026),
);
