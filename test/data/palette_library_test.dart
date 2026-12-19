import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:palette_lab/src/core/color/rgb.dart';
import 'package:palette_lab/src/data/palette_store.dart';
import 'package:palette_lab/src/data/providers.dart';

void main() {
  late MemoryPaletteStore store;
  late ProviderContainer container;

  setUp(() {
    store = MemoryPaletteStore();
    container = ProviderContainer(
      overrides: [paletteStoreProvider.overrideWithValue(store)],
    );
    addTearDown(container.dispose);
  });

  PaletteLibrary library() => container.read(paletteLibraryProvider.notifier);

  test('creates, renames and deletes palettes, saving each change', () async {
    await container.read(paletteLibraryProvider.future);
    final created = await library().create('  Harbour  ', [
      Rgb.black,
      Rgb.white,
    ]);
    expect(created.name, 'Harbour');
    expect((await store.load()).single.id, created.id);

    await library().rename(created.id, 'Harbour at night');
    expect((await store.load()).single.name, 'Harbour at night');

    await library().rename(created.id, '   ');
    expect((await store.load()).single.name, 'Harbour at night');

    await library().delete(created.id);
    expect(await store.load(), isEmpty);
    expect(container.read(paletteLibraryProvider).value, isEmpty);
  });

  test('a blank name falls back to a suggested one', () async {
    await container.read(paletteLibraryProvider.future);
    final created = await library().create('', [
      Rgb.fromValue(0x0B2545),
      Rgb.fromValue(0xF08A4B),
    ]);
    expect(created.name, 'Blue and Orange');
  });

  test('restore puts a deleted palette back', () async {
    await container.read(paletteLibraryProvider.future);
    final created = await library().create('Keep me', [Rgb.black, Rgb.white]);
    await library().delete(created.id);
    await library().restore(created);
    await library().restore(created);
    expect((await store.load()).map((p) => p.id), [created.id]);
  });

  test('updateColors replaces the colours of one palette', () async {
    await container.read(paletteLibraryProvider.future);
    final created = await library().create('Trim', [
      Rgb.black,
      Rgb.white,
      const Rgb(200, 0, 0),
    ]);
    await library().updateColors(created.id, [Rgb.black, Rgb.white]);
    expect((await store.load()).single.colors, [Rgb.black, Rgb.white]);
  });
}
