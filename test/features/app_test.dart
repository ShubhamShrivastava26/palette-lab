import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:palette_lab/src/app.dart';
import 'package:palette_lab/src/data/palette_store.dart';
import 'package:palette_lab/src/data/providers.dart';

void main() {
  late MemoryPaletteStore store;

  Future<void> pumpApp(WidgetTester tester) async {
    tester.view.physicalSize = const Size(1170, 2532);
    tester.view.devicePixelRatio = 3;
    addTearDown(tester.view.reset);
    store = MemoryPaletteStore();
    await tester.pumpWidget(
      ProviderScope(
        overrides: [paletteStoreProvider.overrideWithValue(store)],
        child: const PaletteLabApp(),
      ),
    );
    await tester.pumpAndSettle();
  }

  testWidgets('home shows the start card, an empty library and samples', (
    tester,
  ) async {
    await pumpApp(tester);
    expect(find.text('Palette Lab'), findsWidgets);
    expect(find.text('Choose photo'), findsOneWidget);
    expect(
      find.text('Palettes you save from photos show up here.'),
      findsOneWidget,
    );
    expect(find.text('Sunset'), findsOneWidget);
  });

  testWidgets('a sample palette can be checked, exported and saved', (
    tester,
  ) async {
    final copied = <String>[];
    tester.binding.defaultBinaryMessenger.setMockMethodCallHandler(
      SystemChannels.platform,
      (call) async {
        if (call.method == 'Clipboard.setData') {
          copied.add((call.arguments as Map)['text'] as String);
        }
        return null;
      },
    );

    await pumpApp(tester);
    await tester.tap(find.text('Sunset'));
    await tester.pumpAndSettle();

    // Colours tab: one band per colour.
    expect(find.text('#2B1B3D'), findsOneWidget);

    await tester.tap(find.text('Contrast'));
    await tester.pumpAndSettle();
    expect(find.text('All pairs'), findsOneWidget);
    expect(find.textContaining('AAA'), findsWidgets);

    await tester.tap(find.text('Export'));
    await tester.pumpAndSettle();
    expect(
      find.textContaining('abstract final class SunsetPalette'),
      findsOneWidget,
    );

    await tester.tap(find.text('SwiftUI'));
    await tester.pumpAndSettle();
    await tester.tap(find.byTooltip('Copy code'));
    await tester.pumpAndSettle();
    expect(
      copied.single,
      startsWith('// Sunset, exported from Palette Lab.\nimport SwiftUI'),
    );
    expect(find.text('Copied SwiftUI code'), findsOneWidget);

    await tester.tap(find.text('Save copy'));
    await tester.pumpAndSettle();
    final saved = await store.load();
    expect(saved.single.name, 'Sunset');
    expect(find.byTooltip('Show menu'), findsOneWidget);
  });
}
