import 'dart:typed_data';

import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../core/color/rgb.dart';
import '../../core/extraction/image_palette.dart';
import '../../core/extraction/palette_extractor.dart';

/// Everything the extract screen shows for one picked image.
final class ExtractState {
  const ExtractState({
    required this.imageBytes,
    this.count = 5,
    this.colors = const [],
    this.removed = const {},
    this.isWorking = true,
    this.error,
  });

  final Uint8List imageBytes;

  /// How many colours the user asked for.
  final int count;

  /// The colours found, most common first.
  final List<ExtractedColor> colors;

  /// Colours the user took out of this palette.
  final Set<Rgb> removed;

  final bool isWorking;
  final String? error;

  /// The colours that will be saved.
  List<Rgb> get palette => [
    for (final c in colors)
      if (!removed.contains(c.color)) c.color,
  ];

  ExtractState copyWith({
    int? count,
    List<ExtractedColor>? colors,
    Set<Rgb>? removed,
    bool? isWorking,
    String? error,
  }) => ExtractState(
    imageBytes: imageBytes,
    count: count ?? this.count,
    colors: colors ?? this.colors,
    removed: removed ?? this.removed,
    isWorking: isWorking ?? this.isWorking,
    error: error,
  );
}

/// Runs extraction for one image and re-runs it when the colour count changes.
///
/// The provider is keyed by the image bytes, so each picked photo gets its own
/// controller and the screen can be opened again without stale results.
final extractControllerProvider = NotifierProvider.autoDispose
    .family<ExtractController, ExtractState, Uint8List>(ExtractController.new);

class ExtractController extends Notifier<ExtractState> {
  ExtractController(this.imageBytes);

  final Uint8List imageBytes;

  static const minCount = 3;
  static const maxCount = 8;

  Future<SampledImage>? _sample;
  int _run = 0;

  @override
  ExtractState build() {
    Future.microtask(() => _extract(5));
    return ExtractState(imageBytes: imageBytes);
  }

  void setCount(int count) {
    final clamped = count.clamp(minCount, maxCount);
    if (clamped == state.count) return;
    state = state.copyWith(count: clamped, isWorking: true, removed: const {});
    _extract(clamped);
  }

  void toggleRemoved(Rgb color) {
    final removed = {...state.removed};
    if (!removed.remove(color)) removed.add(color);
    state = state.copyWith(removed: removed);
  }

  Future<void> _extract(int count) async {
    final run = ++_run;
    try {
      final sample = await (_sample ??= sampleImage(imageBytes));
      final colors = await extractPalette(sample, count: count);
      if (run != _run || !ref.mounted) return;
      state = state.copyWith(
        colors: colors,
        isWorking: false,
        error: colors.isEmpty
            ? 'This image has no visible colours to pick.'
            : null,
      );
    } on Object {
      if (run != _run || !ref.mounted) return;
      _sample = null;
      state = state.copyWith(
        isWorking: false,
        error: 'Palette Lab couldn\'t read this image. Try a JPEG or PNG.',
      );
    }
  }
}
