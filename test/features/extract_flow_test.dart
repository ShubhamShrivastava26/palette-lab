import 'dart:typed_data';
import 'dart:ui' as ui;

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:palette_lab/src/core/color/rgb.dart';
import 'package:palette_lab/src/core/extraction/image_palette.dart';
import 'package:palette_lab/src/data/palette_store.dart';
import 'package:palette_lab/src/data/providers.dart';
import 'package:palette_lab/src/features/extract/extract_screen.dart';

const navy = Rgb(11, 37, 69);
const coral = Rgb(232, 115, 90);
const cream = Rgb(247, 243, 232);

/// A 300 x 200 PNG: navy on the left half, then coral, then a strip of cream.
Future<Uint8List> stripedPng() async {
  final recorder = ui.PictureRecorder();
  final canvas = ui.Canvas(recorder);
  void band(double left, double width, Rgb c) => canvas.drawRect(
    ui.Rect.fromLTWH(left, 0, width, 200),
    ui.Paint()..color = ui.Color(0xFF000000 | c.value),
  );
  band(0, 150, navy);
  band(150, 100, coral);
  band(250, 50, cream);
  final image = await recorder.endRecording().toImage(300, 200);
  final data = await image.toByteData(format: ui.ImageByteFormat.png);
  image.dispose();
  return data!.buffer.asUint8List();
}

void main() {
  test('decodes a real image and finds its colours', () async {
    final sample = await sampleImage(await stripedPng());
    expect(sample.rgba.length, lessThanOrEqualTo(128 * 128 * 4));
    final colors = await extractPalette(sample, count: 5);
    expect(colors.map((c) => c.color).take(3), [navy, coral, cream]);
  });

  testWidgets('a picked photo becomes a saved palette', (tester) async {
    tester.view.physicalSize = const Size(1170, 2532);
    tester.view.devicePixelRatio = 3;
    addTearDown(tester.view.reset);
    final store = MemoryPaletteStore();
    final png = (await tester.runAsync(stripedPng))!;

    await tester.pumpWidget(
      ProviderScope(
        overrides: [paletteStoreProvider.overrideWithValue(store)],
        child: MaterialApp(home: ExtractScreen(imageBytes: png)),
      ),
    );
    // Decoding and clustering run on real async work, outside fake time.
    for (var i = 0; i < 20 && find.text('#0B2545').evaluate().isEmpty; i++) {
      await tester.runAsync(
        () => Future<void>.delayed(const Duration(milliseconds: 50)),
      );
      await tester.pump();
    }
    await tester.pumpAndSettle();
    expect(find.text('#0B2545'), findsOneWidget);
    expect(find.text('#E8735A'), findsOneWidget);

    await tester.tap(find.text('Save palette'));
    await tester.pumpAndSettle();
    expect(find.text('Name this palette'), findsOneWidget);
    await tester.tap(find.widgetWithText(FilledButton, 'Save'));
    await tester.pumpAndSettle();

    final saved = (await store.load()).single;
    expect(saved.colors.take(3), [navy, coral, cream]);
    expect(saved.name, 'Blue and Red');
    expect(find.text('Contrast'), findsOneWidget);
  });
}
