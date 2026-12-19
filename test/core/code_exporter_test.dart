import 'package:flutter_test/flutter_test.dart';
import 'package:palette_lab/src/core/color/rgb.dart';
import 'package:palette_lab/src/core/export/code_exporter.dart';

void main() {
  final colors = [
    Rgb.fromValue(0x0B2545),
    Rgb.fromValue(0xC8475B),
    Rgb.fromValue(0xF08A4B),
    Rgb.fromValue(0xF7F3E8),
  ];

  String export(ExportFormat format) =>
      CodeExporter.export(format, paletteName: 'Harbour dusk', colors: colors);

  test('Flutter export has constants and a light ColorScheme', () {
    final code = export(ExportFormat.flutter);
    expect(code, contains('abstract final class HarbourDuskPalette {'));
    expect(code, contains('static const deepBlue = Color(0xFF0B2545);'));
    expect(code, contains('static const colorScheme = ColorScheme('));
    expect(code, contains('surface: HarbourDuskPalette.paleAmber,'));
    expect(code, contains('onSurface: HarbourDuskPalette.deepBlue,'));
    expect(
      code,
      contains('static final theme = ThemeData(colorScheme: colorScheme);'),
    );
  });

  test('Flutter export skips the scheme for a single colour', () {
    final code = CodeExporter.export(
      ExportFormat.flutter,
      paletteName: 'Solo',
      colors: [Rgb.fromValue(0xC8475B)],
    );
    expect(code, isNot(contains('ColorScheme')));
  });

  test('SwiftUI export uses 0 to 1 channel values', () {
    final code = export(ExportFormat.swiftUI);
    expect(code, contains('enum HarbourDuskPalette {'));
    expect(
      code,
      contains(
        'static let deepBlue = Color(red: 0.043, green: 0.145, blue: 0.271) // #0B2545',
      ),
    );
  });

  test('CSS export writes prefixed custom properties', () {
    final code = export(ExportFormat.css);
    expect(code, contains(':root {'));
    expect(code, contains('  --harbour-dusk-deep-blue: #0b2545;'));
  });

  test('hex export is one colour per line, ready for Mesh Studio', () {
    expect(export(ExportFormat.hex), '#0B2545\n#C8475B\n#F08A4B\n#F7F3E8');
  });

  test(
    'theme roles use the lightest colour as surface and the darkest as text',
    () {
      final roles = ThemeRoles.from(colors)!;
      expect(roles.surface, Rgb.fromValue(0xF7F3E8));
      expect(roles.onSurface, Rgb.fromValue(0x0B2545));
      expect(roles.primary, isNot(roles.surface));
      expect(ThemeRoles.from([Rgb.white, Rgb.white]), isNull);
    },
  );
}
