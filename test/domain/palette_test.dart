import 'package:flutter_test/flutter_test.dart';
import 'package:palette_lab/src/core/color/rgb.dart';
import 'package:palette_lab/src/domain/palette.dart';

void main() {
  final palette = Palette(
    id: 'abc',
    name: 'Harbour',
    colors: [Rgb.fromValue(0x0B2545), Rgb.fromValue(0xF08A4B)],
    createdAt: DateTime.utc(2026, 12, 20, 9, 30),
  );

  test('round-trips through JSON', () {
    expect(Palette.fromJson(palette.toJson()), palette);
  });

  test('copyWith changes only what it is given', () {
    final renamed = palette.copyWith(name: 'Harbour at night');
    expect(renamed.name, 'Harbour at night');
    expect(renamed.colors, palette.colors);
    expect(renamed.id, palette.id);
  });

  test('suggests a name from the two most prominent colours', () {
    expect(Palette.suggestName(palette.colors), 'Blue and Orange');
    expect(
      Palette.suggestName([Rgb.fromValue(0x0B2545), Rgb.fromValue(0x13315C)]),
      'Blue',
    );
    expect(Palette.suggestName(const []), 'New palette');
  });
}
