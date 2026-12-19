import 'dart:ui' as ui;

import 'package:flutter/foundation.dart';

import 'palette_extractor.dart';

/// Pixels decoded from a picked image, scaled down for fast clustering.
final class SampledImage {
  const SampledImage(this.rgba);

  final Uint8List rgba;
}

/// Decodes [bytes] at a small size and returns its raw RGBA pixels.
///
/// About 128 pixels on the long side is plenty to find a palette and keeps
/// clustering well under a frame's worth of work per pass.
Future<SampledImage> sampleImage(Uint8List bytes, {int maxSide = 128}) async {
  final buffer = await ui.ImmutableBuffer.fromUint8List(bytes);
  final descriptor = await ui.ImageDescriptor.encoded(buffer);
  final scale =
      maxSide /
      (descriptor.width > descriptor.height
          ? descriptor.width
          : descriptor.height);
  final codec = await descriptor.instantiateCodec(
    targetWidth: scale < 1 ? (descriptor.width * scale).round() : null,
    targetHeight: scale < 1 ? (descriptor.height * scale).round() : null,
  );
  final frame = await codec.getNextFrame();
  final data = await frame.image.toByteData(format: ui.ImageByteFormat.rawRgba);
  frame.image.dispose();
  codec.dispose();
  descriptor.dispose();
  buffer.dispose();
  if (data == null) throw StateError('Could not read the image pixels.');
  return SampledImage(data.buffer.asUint8List());
}

/// Runs [PaletteExtractor] off the UI thread where the platform allows it.
Future<List<ExtractedColor>> extractPalette(
  SampledImage image, {
  required int count,
}) {
  return compute(_extract, (image.rgba, count));
}

List<ExtractedColor> _extract((Uint8List, int) args) =>
    const PaletteExtractor().extract(args.$1, count: args.$2);
