import '../color/color_names.dart';
import '../color/contrast.dart';
import '../color/rgb.dart';

/// The code formats a palette can be copied as.
enum ExportFormat {
  flutter('Flutter', 'dart'),
  swiftUI('SwiftUI', 'swift'),
  css('CSS', 'css'),
  hex('Hex', 'txt');

  const ExportFormat(this.label, this.fileExtension);

  final String label;
  final String fileExtension;
}

/// Turns a palette into code a developer can paste straight into a project.
///
/// Colour names become identifiers ("deep teal" becomes `deepTeal`), and the
/// Flutter output also maps the palette onto a Material [ColorScheme] with
/// readable "on" colours, so it can drive a whole theme.
abstract final class CodeExporter {
  static String export(
    ExportFormat format, {
    required String paletteName,
    required List<Rgb> colors,
  }) {
    final names = ColorNames.describeAll(colors);
    return switch (format) {
      ExportFormat.flutter => _flutter(paletteName, colors, names),
      ExportFormat.swiftUI => _swiftUI(paletteName, colors, names),
      ExportFormat.css => _css(paletteName, colors, names),
      ExportFormat.hex => colors.map((c) => c.hex).join('\n'),
    };
  }

  static String _flutter(
    String paletteName,
    List<Rgb> colors,
    List<String> names,
  ) {
    final type = ColorNames.typeName(paletteName);
    final ids = names.map(ColorNames.identifier).toList();
    String idOf(Rgb color) => '$type.${ids[colors.indexOf(color)]}';
    String argb(Rgb color) => 'Color(0xFF${color.hex.substring(1)})';
    String onColor(Rgb background) =>
        readableOn(background) == Rgb.black ? 'Colors.black' : 'Colors.white';

    final roles = ThemeRoles.from(colors);
    final buffer = StringBuffer()
      ..writeln('// $paletteName, exported from Palette Lab.')
      ..writeln(
        '// On Flutter before 3.47, import package:flutter/material.dart instead.',
      )
      ..writeln("import 'package:material_ui/material_ui.dart';")
      ..writeln()
      ..writeln('abstract final class $type {');
    for (var i = 0; i < colors.length; i++) {
      buffer.writeln('  static const ${ids[i]} = ${argb(colors[i])};');
    }
    if (roles != null) {
      buffer
        ..writeln()
        ..writeln('  static const colorScheme = ColorScheme(')
        ..writeln('    brightness: Brightness.light,')
        ..writeln('    primary: ${idOf(roles.primary)},')
        ..writeln('    onPrimary: ${onColor(roles.primary)},')
        ..writeln('    secondary: ${idOf(roles.secondary)},')
        ..writeln('    onSecondary: ${onColor(roles.secondary)},')
        ..writeln('    error: Color(0xFFB3261E),')
        ..writeln('    onError: Colors.white,')
        ..writeln('    surface: ${idOf(roles.surface)},')
        ..writeln('    onSurface: ${idOf(roles.onSurface)},')
        ..writeln('  );')
        ..writeln()
        ..writeln(
          '  static final theme = ThemeData(colorScheme: colorScheme);',
        );
    }
    buffer.write('}');
    return buffer.toString();
  }

  static String _swiftUI(
    String paletteName,
    List<Rgb> colors,
    List<String> names,
  ) {
    final type = ColorNames.typeName(paletteName);
    String channel(int value) => (value / 255).toStringAsFixed(3);
    final buffer = StringBuffer()
      ..writeln('// $paletteName, exported from Palette Lab.')
      ..writeln('import SwiftUI')
      ..writeln()
      ..writeln('enum $type {');
    for (var i = 0; i < colors.length; i++) {
      final c = colors[i];
      buffer.writeln(
        '    static let ${ColorNames.identifier(names[i])} = '
        'Color(red: ${channel(c.r)}, green: ${channel(c.g)}, blue: ${channel(c.b)}) // ${c.hex}',
      );
    }
    buffer.write('}');
    return buffer.toString();
  }

  static String _css(String paletteName, List<Rgb> colors, List<String> names) {
    final prefix = ColorNames.kebab(paletteName);
    final buffer = StringBuffer()
      ..writeln('/* $paletteName, exported from Palette Lab. */')
      ..writeln(':root {');
    for (var i = 0; i < colors.length; i++) {
      final name = ColorNames.kebab(names[i]);
      buffer.writeln(
        '  --${prefix.isEmpty ? '' : '$prefix-'}$name: ${colors[i].hex.toLowerCase()};',
      );
    }
    buffer.write('}');
    return buffer.toString();
  }
}

/// A light Material theme picked from a palette.
///
/// The surface is the lightest colour, the text on it is the darkest, and the
/// primary and secondary are the most colourful remaining colours that still
/// stand out from the surface.
final class ThemeRoles {
  const ThemeRoles({
    required this.primary,
    required this.secondary,
    required this.surface,
    required this.onSurface,
  });

  final Rgb primary;
  final Rgb secondary;
  final Rgb surface;
  final Rgb onSurface;

  /// Null when there are fewer than two distinct colours to build a theme from.
  static ThemeRoles? from(List<Rgb> colors) {
    final unique = colors.toSet().toList();
    if (unique.length < 2) return null;
    final byLightness = [...unique]
      ..sort((a, b) => a.luminance.compareTo(b.luminance));
    final surface = byLightness.last;
    final onSurface = byLightness.first;
    final rest = unique.where((c) => c != surface).toList()
      ..sort((a, b) => _score(b, surface).compareTo(_score(a, surface)));
    final primary = rest.first;
    final secondary = rest.length > 1 ? rest[1] : primary;
    return ThemeRoles(
      primary: primary,
      secondary: secondary,
      surface: surface,
      onSurface: onSurface,
    );
  }

  /// Rewards colourful colours with at least large-text contrast on the surface.
  static double _score(Rgb color, Rgb surface) {
    final saturation = color.toHsl().saturation;
    final ratio = contrastRatio(color, surface);
    return saturation + (ratio >= 3 ? 1 : 0) + ratio / 21;
  }
}
