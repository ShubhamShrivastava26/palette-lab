import 'dart:math' as math;
import 'dart:typed_data';

import '../color/rgb.dart';

/// One colour found in an image, with the share of pixels it stands for.
final class ExtractedColor {
  const ExtractedColor(this.color, this.share);

  final Rgb color;

  /// Fraction of the sampled pixels closest to this colour, from 0 to 1.
  final double share;

  @override
  String toString() =>
      'ExtractedColor(${color.hex}, ${(share * 100).round()}%)';
}

/// Finds the main colours in an image with k-means clustering in CIELAB space.
///
/// Clustering in Lab rather than RGB groups colours the way people see them,
/// so a palette doesn't end up with three near-identical greens and no accent.
/// Results are deterministic for the same pixels and settings, because the
/// starting centres come from a seeded k-means++ pass.
final class PaletteExtractor {
  const PaletteExtractor({
    this.maxIterations = 24,
    this.minDistance = 10,
    this.seed = 7,
  });

  /// Upper bound on refinement passes. Most images settle well before this.
  final int maxIterations;

  /// Colours closer than this in Lab (CIE76) are merged, so every swatch looks distinct.
  final double minDistance;

  /// Seed for picking the starting centres.
  final int seed;

  /// Extracts up to [count] colours from raw RGBA bytes, most common first.
  ///
  /// Pixels that are mostly transparent are skipped. Fewer than [count] colours
  /// come back when the image doesn't have that many distinct ones.
  List<ExtractedColor> extract(Uint8List rgba, {required int count}) {
    assert(count > 0);
    final samples = _samples(rgba);
    if (samples.isEmpty) return const [];

    // Collapse identical pixels first: flat graphics and screenshots have few
    // unique colours, and weighting them keeps the clustering fast and exact.
    final weights = <int, int>{};
    for (final value in samples) {
      weights[value] = (weights[value] ?? 0) + 1;
    }
    final points = weights.keys.map((v) => Rgb.fromValue(v).toLab()).toList();
    final pointWeights = weights.values.toList();
    final total = samples.length;

    final k = math.min(count, points.length);
    var centres = _seedCentres(points, pointWeights, k);
    final assignment = List<int>.filled(points.length, 0);

    for (var iteration = 0; iteration < maxIterations; iteration++) {
      var changed = false;
      for (var i = 0; i < points.length; i++) {
        final nearest = _nearest(points[i], centres);
        if (nearest != assignment[i]) {
          assignment[i] = nearest;
          changed = true;
        }
      }
      centres = _recentre(points, pointWeights, assignment, centres);
      if (!changed && iteration > 0) break;
    }

    final counts = List<int>.filled(centres.length, 0);
    for (var i = 0; i < points.length; i++) {
      counts[assignment[i]] += pointWeights[i];
    }

    final clusters = [
      for (var c = 0; c < centres.length; c++)
        if (counts[c] > 0) (lab: centres[c], weight: counts[c]),
    ]..sort((a, b) => b.weight.compareTo(a.weight));

    // Merge clusters that ended up looking the same into the larger one.
    final kept = <({Lab lab, int weight})>[];
    for (final cluster in clusters) {
      final index = kept.indexWhere(
        (k) => k.lab.distanceTo(cluster.lab) < minDistance,
      );
      if (index == -1) {
        kept.add(cluster);
      } else {
        final k = kept[index];
        kept[index] = (lab: k.lab, weight: k.weight + cluster.weight);
      }
    }
    kept.sort((a, b) => b.weight.compareTo(a.weight));

    return [
      for (final cluster in kept)
        ExtractedColor(cluster.lab.toRgb(), cluster.weight / total),
    ];
  }

  static List<int> _samples(Uint8List rgba) {
    final values = <int>[];
    for (var i = 0; i + 3 < rgba.length; i += 4) {
      if (rgba[i + 3] < 128) continue;
      values.add((rgba[i] << 16) | (rgba[i + 1] << 8) | rgba[i + 2]);
    }
    return values;
  }

  /// k-means++: each new centre is picked with probability proportional to its
  /// squared distance from the nearest centre so far, so centres start spread out.
  List<Lab> _seedCentres(List<Lab> points, List<int> weights, int k) {
    final random = math.Random(seed);
    var first = 0;
    for (var i = 1; i < points.length; i++) {
      if (weights[i] > weights[first]) first = i;
    }
    final centres = <Lab>[points[first]];
    final distances = List<double>.generate(
      points.length,
      (i) => points[i].distanceSquaredTo(points[first]),
    );
    while (centres.length < k) {
      var sum = 0.0;
      for (var i = 0; i < points.length; i++) {
        sum += distances[i] * weights[i];
      }
      if (sum == 0) break;
      var target = random.nextDouble() * sum;
      var chosen = points.length - 1;
      for (var i = 0; i < points.length; i++) {
        target -= distances[i] * weights[i];
        if (target <= 0) {
          chosen = i;
          break;
        }
      }
      final centre = points[chosen];
      centres.add(centre);
      for (var i = 0; i < points.length; i++) {
        distances[i] = math.min(
          distances[i],
          points[i].distanceSquaredTo(centre),
        );
      }
    }
    return centres;
  }

  static int _nearest(Lab point, List<Lab> centres) {
    var best = 0;
    var bestDistance = double.infinity;
    for (var c = 0; c < centres.length; c++) {
      final d = point.distanceSquaredTo(centres[c]);
      if (d < bestDistance) {
        bestDistance = d;
        best = c;
      }
    }
    return best;
  }

  static List<Lab> _recentre(
    List<Lab> points,
    List<int> weights,
    List<int> assignment,
    List<Lab> previous,
  ) {
    final k = previous.length;
    final sumL = List<double>.filled(k, 0);
    final sumA = List<double>.filled(k, 0);
    final sumB = List<double>.filled(k, 0);
    final sumW = List<int>.filled(k, 0);
    for (var i = 0; i < points.length; i++) {
      final c = assignment[i], w = weights[i], p = points[i];
      sumL[c] += p.l * w;
      sumA[c] += p.a * w;
      sumB[c] += p.b * w;
      sumW[c] += w;
    }
    return [
      for (var c = 0; c < k; c++)
        sumW[c] == 0
            ? previous[c]
            : Lab(sumL[c] / sumW[c], sumA[c] / sumW[c], sumB[c] / sumW[c]),
    ];
  }
}
