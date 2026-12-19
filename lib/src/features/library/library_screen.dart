import 'package:flutter/foundation.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:image_picker/image_picker.dart';
import 'package:material_ui/material_ui.dart';

import '../../data/providers.dart';
import '../../domain/palette.dart';
import '../../domain/sample_palettes.dart';
import '../extract/extract_screen.dart';
import '../palette/palette_screen.dart';
import 'palette_card.dart';

/// Home: start a palette from a photo, and browse saved and sample palettes.
class LibraryScreen extends ConsumerWidget {
  const LibraryScreen({super.key});

  Future<void> _pick(BuildContext context, ImageSource source) async {
    final messenger = ScaffoldMessenger.of(context);
    try {
      final file = await ImagePicker().pickImage(
        source: source,
        maxWidth: 1600,
      );
      if (file == null || !context.mounted) return;
      final bytes = await file.readAsBytes();
      if (!context.mounted) return;
      await Navigator.of(context).push(
        MaterialPageRoute<void>(
          builder: (_) => ExtractScreen(imageBytes: bytes),
        ),
      );
    } on Exception {
      messenger.showSnackBar(
        const SnackBar(content: Text('Palette Lab couldn\'t open the photo.')),
      );
    }
  }

  void _open(BuildContext context, Palette palette, {bool isSample = false}) {
    Navigator.of(context).push(
      MaterialPageRoute<void>(
        builder: (_) => PaletteScreen(
          paletteId: palette.id,
          sample: isSample ? palette : null,
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final library = ref.watch(paletteLibraryProvider);
    final theme = Theme.of(context);
    final hasCamera =
        !kIsWeb &&
        (defaultTargetPlatform == TargetPlatform.iOS ||
            defaultTargetPlatform == TargetPlatform.android);

    return Scaffold(
      body: CustomScrollView(
        slivers: [
          const SliverAppBar.large(title: Text('Palette Lab')),
          SliverPadding(
            padding: const EdgeInsets.fromLTRB(20, 0, 20, 8),
            sliver: SliverToBoxAdapter(
              child: _StartCard(
                onGallery: () => _pick(context, ImageSource.gallery),
                onCamera: hasCamera
                    ? () => _pick(context, ImageSource.camera)
                    : null,
              ),
            ),
          ),
          _SectionHeader(title: 'Your palettes'),
          switch (library) {
            AsyncData(:final value) when value.isEmpty => SliverPadding(
              padding: const EdgeInsets.symmetric(horizontal: 20),
              sliver: SliverToBoxAdapter(
                child: Text(
                  'Palettes you save from photos show up here.',
                  style: theme.textTheme.bodyMedium?.copyWith(
                    color: theme.colorScheme.onSurfaceVariant,
                  ),
                ),
              ),
            ),
            AsyncData(:final value) => _PaletteGrid(
              palettes: value,
              onTap: (p) => _open(context, p),
            ),
            AsyncError() => const SliverToBoxAdapter(
              child: Padding(
                padding: EdgeInsets.symmetric(horizontal: 20),
                child: Text('Your saved palettes couldn\'t be loaded.'),
              ),
            ),
            _ => const SliverToBoxAdapter(
              child: Center(child: CircularProgressIndicator()),
            ),
          },
          _SectionHeader(title: 'Samples to explore'),
          _PaletteGrid(
            palettes: samplePalettes,
            onTap: (p) => _open(context, p, isSample: true),
          ),
          const SliverToBoxAdapter(child: SizedBox(height: 32)),
        ],
      ),
    );
  }
}

class _StartCard extends StatelessWidget {
  const _StartCard({required this.onGallery, this.onCamera});

  final VoidCallback onGallery;
  final VoidCallback? onCamera;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final scheme = theme.colorScheme;
    return Card(
      color: scheme.primaryContainer,
      child: Padding(
        padding: const EdgeInsets.all(20),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              'Turn a photo into a palette',
              style: theme.textTheme.titleLarge?.copyWith(
                color: scheme.onPrimaryContainer,
              ),
            ),
            const SizedBox(height: 6),
            Text(
              'Pick a photo or screenshot. Palette Lab finds its main colours, '
              'checks which pairs are readable, and writes the code.',
              style: theme.textTheme.bodyMedium?.copyWith(
                color: scheme.onPrimaryContainer,
              ),
            ),
            const SizedBox(height: 16),
            Wrap(
              spacing: 12,
              runSpacing: 8,
              children: [
                FilledButton.icon(
                  onPressed: onGallery,
                  icon: const Icon(Icons.photo_library_outlined),
                  label: const Text('Choose photo'),
                ),
                if (onCamera != null)
                  OutlinedButton.icon(
                    onPressed: onCamera,
                    icon: const Icon(Icons.photo_camera_outlined),
                    label: const Text('Take photo'),
                  ),
              ],
            ),
          ],
        ),
      ),
    );
  }
}

class _SectionHeader extends StatelessWidget {
  const _SectionHeader({required this.title});

  final String title;

  @override
  Widget build(BuildContext context) {
    return SliverPadding(
      padding: const EdgeInsets.fromLTRB(20, 24, 20, 12),
      sliver: SliverToBoxAdapter(
        child: Text(title, style: Theme.of(context).textTheme.titleMedium),
      ),
    );
  }
}

class _PaletteGrid extends StatelessWidget {
  const _PaletteGrid({required this.palettes, required this.onTap});

  final List<Palette> palettes;
  final ValueChanged<Palette> onTap;

  @override
  Widget build(BuildContext context) {
    return SliverPadding(
      padding: const EdgeInsets.symmetric(horizontal: 20),
      sliver: SliverGrid.builder(
        gridDelegate: const SliverGridDelegateWithMaxCrossAxisExtent(
          maxCrossAxisExtent: 260,
          mainAxisSpacing: 12,
          crossAxisSpacing: 12,
          childAspectRatio: 1.25,
        ),
        itemCount: palettes.length,
        itemBuilder: (context, index) {
          final palette = palettes[index];
          return PaletteCard(palette: palette, onTap: () => onTap(palette));
        },
      ),
    );
  }
}
