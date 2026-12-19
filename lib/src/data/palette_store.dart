import 'dart:convert';

import 'package:shared_preferences/shared_preferences.dart';

import '../domain/palette.dart';

/// Where saved palettes live. Kept behind an interface so tests and a later
/// cloud sync can swap the storage without touching the UI.
abstract interface class PaletteStore {
  Future<List<Palette>> load();
  Future<void> save(List<Palette> palettes);
}

/// Saves palettes on the device as one JSON list in shared preferences.
final class LocalPaletteStore implements PaletteStore {
  LocalPaletteStore({SharedPreferencesAsync? preferences})
    : _preferences = preferences ?? SharedPreferencesAsync();

  static const _key = 'palettes.v1';

  final SharedPreferencesAsync _preferences;

  @override
  Future<List<Palette>> load() async {
    final raw = await _preferences.getString(_key);
    if (raw == null) return const [];
    final list = jsonDecode(raw) as List<Object?>;
    return [
      for (final item in list)
        Palette.fromJson((item! as Map).cast<String, Object?>()),
    ];
  }

  @override
  Future<void> save(List<Palette> palettes) => _preferences.setString(
    _key,
    jsonEncode([for (final palette in palettes) palette.toJson()]),
  );
}

/// Keeps palettes in memory only. Used by tests and previews.
final class MemoryPaletteStore implements PaletteStore {
  MemoryPaletteStore([List<Palette> initial = const []])
    : _palettes = [...initial];

  List<Palette> _palettes;

  @override
  Future<List<Palette>> load() async => List.unmodifiable(_palettes);

  @override
  Future<void> save(List<Palette> palettes) async => _palettes = [...palettes];
}
