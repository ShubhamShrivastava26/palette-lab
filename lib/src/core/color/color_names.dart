import 'rgb.dart';

/// Gives palette colours short, readable names such as "deep teal" or "light amber".
///
/// The names are used in the UI and as identifiers in exported code, so they are
/// based only on hue and lightness and are always unique within a palette.
abstract final class ColorNames {
  static const _hues = <(double, String)>[
    (15, 'red'),
    (40, 'orange'),
    (50, 'amber'),
    (65, 'yellow'),
    (85, 'lime'),
    (150, 'green'),
    (185, 'teal'),
    (200, 'cyan'),
    (230, 'blue'),
    (255, 'indigo'),
    (285, 'violet'),
    (330, 'pink'),
    (345, 'rose'),
    (360, 'red'),
  ];

  /// A two-word-at-most name for [color], such as "deep teal".
  static String describe(Rgb color) {
    final hsl = color.toHsl();
    final l = hsl.lightness;
    if (hsl.saturation < 0.12 || l < 0.06 || l > 0.96) {
      if (l < 0.12) return 'ink';
      if (l < 0.35) return 'charcoal';
      if (l < 0.6) return 'slate';
      if (l < 0.85) return 'mist';
      return 'paper';
    }
    final hue = _hues.firstWhere((entry) => hsl.hue < entry.$1).$2;
    if (l < 0.3) return 'deep $hue';
    if (l < 0.45) return 'dark $hue';
    if (l > 0.8) return 'pale $hue';
    if (l > 0.65) return 'light $hue';
    return hue;
  }

  /// Names for every colour in order, numbered where two would otherwise match.
  static List<String> describeAll(List<Rgb> colors) {
    final base = colors.map(describe).toList();
    final totals = <String, int>{};
    for (final name in base) {
      totals[name] = (totals[name] ?? 0) + 1;
    }
    final seen = <String, int>{};
    return [
      for (final name in base)
        if (totals[name] == 1)
          name
        else
          '$name ${seen[name] = (seen[name] ?? 0) + 1}',
    ];
  }

  /// A lowerCamelCase identifier for a name, such as `deepTeal` or `slate2`.
  static String identifier(String name) {
    final words = name
        .split(RegExp(r'[^A-Za-z0-9]+'))
        .where((word) => word.isNotEmpty)
        .toList();
    if (words.isEmpty) return 'color';
    final buffer = StringBuffer(words.first.toLowerCase());
    for (final word in words.skip(1)) {
      buffer.write(word[0].toUpperCase() + word.substring(1).toLowerCase());
    }
    final result = buffer.toString();
    return RegExp(r'^[0-9]').hasMatch(result) ? 'c$result' : result;
  }

  /// An UpperCamelCase type name, such as `SunsetPalette` from "Sunset".
  static String typeName(String name, {String suffix = 'Palette'}) {
    final id = identifier(name);
    final upper = id[0].toUpperCase() + id.substring(1);
    return upper.endsWith(suffix) ? upper : '$upper$suffix';
  }

  /// A kebab-case name for CSS custom properties, such as `deep-teal`.
  static String kebab(String name) => name
      .toLowerCase()
      .split(RegExp(r'[^a-z0-9]+'))
      .where((word) => word.isNotEmpty)
      .join('-');
}
