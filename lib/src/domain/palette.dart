import '../core/color/color_names.dart';
import '../core/color/rgb.dart';

/// A named, saved set of colours.
final class Palette {
  const Palette({
    required this.id,
    required this.name,
    required this.colors,
    required this.createdAt,
  });

  final String id;
  final String name;
  final List<Rgb> colors;
  final DateTime createdAt;

  /// A readable name for each colour, such as "deep teal", in palette order.
  List<String> get colorNames => ColorNames.describeAll(colors);

  Palette copyWith({String? name, List<Rgb>? colors}) => Palette(
    id: id,
    name: name ?? this.name,
    colors: colors ?? this.colors,
    createdAt: createdAt,
  );

  Map<String, Object> toJson() => {
    'id': id,
    'name': name,
    'colors': [for (final color in colors) color.hex],
    'createdAt': createdAt.toUtc().toIso8601String(),
  };

  factory Palette.fromJson(Map<String, Object?> json) => Palette(
    id: json['id']! as String,
    name: json['name']! as String,
    colors: [
      for (final hex in json['colors']! as List<Object?>)
        Rgb.tryParse(hex! as String) ?? Rgb.black,
    ],
    createdAt: DateTime.parse(json['createdAt']! as String),
  );

  /// A short name from the two most prominent colours, such as "Teal and Amber".
  static String suggestName(List<Rgb> colors) {
    if (colors.isEmpty) return 'New palette';
    String word(Rgb color) {
      final name = ColorNames.describe(color).split(' ').last;
      return name[0].toUpperCase() + name.substring(1);
    }

    final first = word(colors.first);
    final second = colors
        .skip(1)
        .map(word)
        .firstWhere((name) => name != first, orElse: () => '');
    return second.isEmpty ? first : '$first and $second';
  }

  @override
  bool operator ==(Object other) =>
      other is Palette &&
      other.id == id &&
      other.name == name &&
      other.createdAt == createdAt &&
      _listEquals(other.colors, colors);

  @override
  int get hashCode => Object.hash(id, name, createdAt, Object.hashAll(colors));

  static bool _listEquals(List<Rgb> a, List<Rgb> b) {
    if (a.length != b.length) return false;
    for (var i = 0; i < a.length; i++) {
      if (a[i] != b[i]) return false;
    }
    return true;
  }
}
