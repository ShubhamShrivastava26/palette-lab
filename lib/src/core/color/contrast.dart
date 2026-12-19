import 'rgb.dart';

/// How a text and background pair rates against WCAG 2.x contrast guidelines.
enum ContrastRating {
  /// At least 7:1. Readable for body text at the strictest level.
  aaa('AAA', 'Great for any text'),

  /// At least 4.5:1. The usual minimum for body text.
  aa('AA', 'Good for body text'),

  /// At least 3:1. Only for large text (24 px, or 18.5 px bold) and icons.
  aaLarge('AA Large', 'Large text and icons only'),

  /// Below 3:1. Too faint to rely on for reading.
  fail('Fail', 'Hard to read');

  const ContrastRating(this.label, this.description);

  final String label;
  final String description;

  /// True when the pair is safe for normal body text.
  bool get passesBodyText => this == aaa || this == aa;

  static ContrastRating forRatio(double ratio) {
    if (ratio >= 7) return aaa;
    if (ratio >= 4.5) return aa;
    if (ratio >= 3) return aaLarge;
    return fail;
  }
}

/// The WCAG contrast ratio between two colours, from 1 (identical) to 21 (black on white).
///
/// The order doesn't matter: the lighter colour always goes on top of the fraction.
double contrastRatio(Rgb a, Rgb b) {
  final la = a.luminance, lb = b.luminance;
  final lighter = la > lb ? la : lb;
  final darker = la > lb ? lb : la;
  return (lighter + 0.05) / (darker + 0.05);
}

/// Black or white, whichever reads better on [background].
Rgb readableOn(Rgb background) =>
    contrastRatio(background, Rgb.black) >= contrastRatio(background, Rgb.white)
    ? Rgb.black
    : Rgb.white;

/// One text colour on one background, with its ratio and rating worked out.
final class ContrastPair {
  ContrastPair({required this.foreground, required this.background})
    : ratio = contrastRatio(foreground, background);

  final Rgb foreground;
  final Rgb background;
  final double ratio;

  ContrastRating get rating => ContrastRating.forRatio(ratio);

  /// The ratio as people usually write it, such as `4.6:1`.
  String get ratioLabel => '${ratio.toStringAsFixed(ratio >= 10 ? 0 : 1)}:1';
}

/// Every ordered pair of distinct colours from [colors], best contrast first.
///
/// Both directions of a pair have the same ratio, so each unordered pair appears
/// once, with the darker colour as the text, which is the more common way round.
List<ContrastPair> allPairs(List<Rgb> colors) {
  final unique = colors.toSet().toList();
  final pairs = <ContrastPair>[];
  for (var i = 0; i < unique.length; i++) {
    for (var j = i + 1; j < unique.length; j++) {
      final a = unique[i], b = unique[j];
      final darkerFirst = a.luminance <= b.luminance;
      pairs.add(
        ContrastPair(
          foreground: darkerFirst ? a : b,
          background: darkerFirst ? b : a,
        ),
      );
    }
  }
  pairs.sort((x, y) => y.ratio.compareTo(x.ratio));
  return pairs;
}
