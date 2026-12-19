import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

import '../../data/providers.dart';
import '../../domain/palette.dart';
import 'colors_tab.dart';
import 'contrast_tab.dart';
import 'export_tab.dart';

/// One palette, with its colours, a contrast checker and code export.
///
/// Saved palettes are looked up by [paletteId] so edits show up straight away.
/// Sample palettes aren't stored, so they're passed in as [sample] instead.
class PaletteScreen extends ConsumerWidget {
  const PaletteScreen({super.key, required this.paletteId, this.sample});

  final String paletteId;
  final Palette? sample;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final palette =
        sample ??
        ref
            .watch(paletteLibraryProvider)
            .value
            ?.where((p) => p.id == paletteId)
            .firstOrNull;

    if (palette == null) {
      return Scaffold(
        appBar: AppBar(),
        body: const Center(child: Text('This palette is no longer here.')),
      );
    }

    final isSample = sample != null;
    return DefaultTabController(
      length: 3,
      child: Scaffold(
        appBar: AppBar(
          title: Text(palette.name),
          actions: [
            if (isSample)
              TextButton.icon(
                onPressed: () => _saveCopy(context, ref, palette),
                icon: const Icon(Icons.bookmark_add_outlined),
                label: const Text('Save copy'),
              )
            else
              PopupMenuButton<_Action>(
                onSelected: (action) => switch (action) {
                  _Action.rename => _rename(context, ref, palette),
                  _Action.delete => _delete(context, ref, palette),
                },
                itemBuilder: (_) => const [
                  PopupMenuItem(value: _Action.rename, child: Text('Rename')),
                  PopupMenuItem(value: _Action.delete, child: Text('Delete')),
                ],
              ),
          ],
          bottom: const TabBar(
            tabs: [
              Tab(text: 'Colours'),
              Tab(text: 'Contrast'),
              Tab(text: 'Export'),
            ],
          ),
        ),
        body: TabBarView(
          children: [
            ColorsTab(palette: palette, editable: !isSample),
            ContrastTab(colors: palette.colors),
            ExportTab(palette: palette),
          ],
        ),
      ),
    );
  }

  Future<void> _saveCopy(
    BuildContext context,
    WidgetRef ref,
    Palette palette,
  ) async {
    final copy = await ref
        .read(paletteLibraryProvider.notifier)
        .create(palette.name, palette.colors);
    if (!context.mounted) return;
    Navigator.of(context).pushReplacement(
      MaterialPageRoute<void>(
        builder: (_) => PaletteScreen(paletteId: copy.id),
      ),
    );
  }

  Future<void> _rename(
    BuildContext context,
    WidgetRef ref,
    Palette palette,
  ) async {
    final controller = TextEditingController(text: palette.name);
    final name = await showDialog<String>(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text('Rename palette'),
        content: TextField(
          controller: controller,
          autofocus: true,
          textCapitalization: TextCapitalization.words,
          decoration: const InputDecoration(border: OutlineInputBorder()),
          onSubmitted: (value) => Navigator.pop(context, value),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context),
            child: const Text('Cancel'),
          ),
          FilledButton(
            onPressed: () => Navigator.pop(context, controller.text),
            child: const Text('Rename'),
          ),
        ],
      ),
    );
    controller.dispose();
    if (name != null) {
      await ref.read(paletteLibraryProvider.notifier).rename(palette.id, name);
    }
  }

  Future<void> _delete(
    BuildContext context,
    WidgetRef ref,
    Palette palette,
  ) async {
    final library = ref.read(paletteLibraryProvider.notifier);
    final messenger = ScaffoldMessenger.of(context);
    Navigator.of(context).pop();
    await library.delete(palette.id);
    messenger.showSnackBar(
      SnackBar(
        content: Text('Deleted ${palette.name}'),
        action: SnackBarAction(
          label: 'Undo',
          onPressed: () => library.restore(palette),
        ),
      ),
    );
  }
}

enum _Action { rename, delete }
