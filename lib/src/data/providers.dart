import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../core/color/rgb.dart';
import '../domain/palette.dart';
import 'palette_store.dart';

/// The storage backend. Overridden with [MemoryPaletteStore] in tests.
final paletteStoreProvider = Provider<PaletteStore>(
  (ref) => LocalPaletteStore(),
);

/// The user's saved palettes, newest first.
final paletteLibraryProvider =
    AsyncNotifierProvider<PaletteLibrary, List<Palette>>(PaletteLibrary.new);

class PaletteLibrary extends AsyncNotifier<List<Palette>> {
  PaletteStore get _store => ref.read(paletteStoreProvider);

  @override
  Future<List<Palette>> build() async {
    final palettes = await _store.load();
    return [...palettes]..sort((a, b) => b.createdAt.compareTo(a.createdAt));
  }

  /// Saves a new palette and returns it.
  Future<Palette> create(String name, List<Rgb> colors) async {
    final now = DateTime.now();
    final palette = Palette(
      id: now.microsecondsSinceEpoch.toRadixString(36),
      name: name.trim().isEmpty ? Palette.suggestName(colors) : name.trim(),
      colors: colors,
      createdAt: now,
    );
    await _write([palette, ...await future]);
    return palette;
  }

  Future<void> rename(String id, String name) async {
    final trimmed = name.trim();
    if (trimmed.isEmpty) return;
    await _write([
      for (final p in await future) p.id == id ? p.copyWith(name: trimmed) : p,
    ]);
  }

  Future<void> updateColors(String id, List<Rgb> colors) async {
    await _write([
      for (final p in await future) p.id == id ? p.copyWith(colors: colors) : p,
    ]);
  }

  Future<void> delete(String id) async {
    await _write([
      for (final p in await future)
        if (p.id != id) p,
    ]);
  }

  /// Puts a deleted palette back where it was, for the undo action.
  Future<void> restore(Palette palette) async {
    final palettes = [...await future];
    if (palettes.any((p) => p.id == palette.id)) return;
    palettes
      ..add(palette)
      ..sort((a, b) => b.createdAt.compareTo(a.createdAt));
    await _write(palettes);
  }

  Future<void> _write(List<Palette> palettes) async {
    state = AsyncData(palettes);
    await _store.save(palettes);
  }
}
