import 'dart:typed_data';

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

import '../../core/color/color_names.dart';
import '../../core/color/rgb.dart';
import '../../core/extraction/palette_extractor.dart';
import '../../data/providers.dart';
import '../../domain/palette.dart';
import '../../shared/rgb_color.dart';
import '../palette/palette_screen.dart';
import 'extract_controller.dart';

/// Shows the picked photo and the palette found in it, ready to tweak and save.
class ExtractScreen extends ConsumerWidget {
  const ExtractScreen({super.key, required this.imageBytes});

  final Uint8List imageBytes;

  Future<void> _save(
    BuildContext context,
    WidgetRef ref,
    ExtractState state,
  ) async {
    final name = await showDialog<String>(
      context: context,
      builder: (_) => _NameDialog(initial: Palette.suggestName(state.palette)),
    );
    if (name == null || !context.mounted) return;
    final palette = await ref
        .read(paletteLibraryProvider.notifier)
        .create(name, state.palette);
    if (!context.mounted) return;
    Navigator.of(context).pushReplacement(
      MaterialPageRoute<void>(
        builder: (_) => PaletteScreen(paletteId: palette.id),
      ),
    );
  }

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final provider = extractControllerProvider(imageBytes);
    final state = ref.watch(provider);
    final controller = ref.read(provider.notifier);
    final theme = Theme.of(context);
    final canSave = !state.isWorking && state.palette.length >= 2;

    return Scaffold(
      appBar: AppBar(title: const Text('New palette')),
      body: SafeArea(
        child: LayoutBuilder(
          builder: (context, constraints) {
            final wide = constraints.maxWidth > 720;
            final photo = _Photo(bytes: imageBytes);
            final panel = ListView(
              padding: const EdgeInsets.fromLTRB(20, 8, 20, 24),
              children: [
                if (!wide) ...[
                  SizedBox(height: constraints.maxHeight * 0.38, child: photo),
                  const SizedBox(height: 20),
                ],
                Row(
                  children: [
                    Text('Colours', style: theme.textTheme.titleMedium),
                    const Spacer(),
                    if (state.isWorking)
                      const SizedBox.square(
                        dimension: 18,
                        child: CircularProgressIndicator(strokeWidth: 2),
                      ),
                  ],
                ),
                const SizedBox(height: 12),
                if (state.error != null)
                  Text(
                    state.error!,
                    style: TextStyle(color: theme.colorScheme.error),
                  )
                else
                  _SwatchGrid(state: state, onToggle: controller.toggleRemoved),
                const SizedBox(height: 20),
                Text(
                  'How many colours: ${state.count}',
                  style: theme.textTheme.labelLarge,
                ),
                Slider(
                  value: state.count.toDouble(),
                  min: ExtractController.minCount.toDouble(),
                  max: ExtractController.maxCount.toDouble(),
                  divisions:
                      ExtractController.maxCount - ExtractController.minCount,
                  label: '${state.count}',
                  onChanged: (v) => controller.setCount(v.round()),
                ),
                Text(
                  'Tap a colour to leave it out. Bigger bars mean more of the photo.',
                  style: theme.textTheme.bodySmall?.copyWith(
                    color: theme.colorScheme.onSurfaceVariant,
                  ),
                ),
              ],
            );
            if (!wide) return panel;
            return Row(
              children: [
                Expanded(
                  child: Padding(
                    padding: const EdgeInsets.all(20),
                    child: photo,
                  ),
                ),
                SizedBox(width: 380, child: panel),
              ],
            );
          },
        ),
      ),
      bottomNavigationBar: SafeArea(
        minimum: const EdgeInsets.fromLTRB(20, 0, 20, 16),
        child: FilledButton.icon(
          onPressed: canSave ? () => _save(context, ref, state) : null,
          icon: const Icon(Icons.bookmark_add_outlined),
          label: const Text('Save palette'),
          style: FilledButton.styleFrom(minimumSize: const Size.fromHeight(52)),
        ),
      ),
    );
  }
}

class _Photo extends StatelessWidget {
  const _Photo({required this.bytes});

  final Uint8List bytes;

  @override
  Widget build(BuildContext context) {
    return ClipRRect(
      borderRadius: BorderRadius.circular(24),
      child: ColoredBox(
        color: Theme.of(context).colorScheme.surfaceContainerHighest,
        child: Image.memory(bytes, fit: BoxFit.contain, gaplessPlayback: true),
      ),
    );
  }
}

class _SwatchGrid extends StatelessWidget {
  const _SwatchGrid({required this.state, required this.onToggle});

  final ExtractState state;
  final ValueChanged<Rgb> onToggle;

  @override
  Widget build(BuildContext context) {
    final names = ColorNames.describeAll([
      for (final c in state.colors) c.color,
    ]);
    return AnimatedSwitcher(
      duration: const Duration(milliseconds: 250),
      child: Column(
        key: ValueKey(state.colors.map((c) => c.color.value).join(',')),
        children: [
          for (var i = 0; i < state.colors.length; i++)
            _SwatchRow(
              extracted: state.colors[i],
              name: names[i],
              removed: state.removed.contains(state.colors[i].color),
              onTap: () => onToggle(state.colors[i].color),
            ),
        ],
      ),
    );
  }
}

class _SwatchRow extends StatelessWidget {
  const _SwatchRow({
    required this.extracted,
    required this.name,
    required this.removed,
    required this.onTap,
  });

  final ExtractedColor extracted;
  final String name;
  final bool removed;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final color = extracted.color;
    final percent = (extracted.share * 100).round();
    return Semantics(
      button: true,
      toggled: !removed,
      label: '$name, ${color.hex}, $percent percent of the photo',
      child: InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(14),
        child: AnimatedOpacity(
          duration: const Duration(milliseconds: 200),
          opacity: removed ? 0.35 : 1,
          child: Padding(
            padding: const EdgeInsets.symmetric(vertical: 6),
            child: Row(
              children: [
                Container(
                  width: 44,
                  height: 44,
                  decoration: BoxDecoration(
                    color: color.color,
                    borderRadius: BorderRadius.circular(12),
                    border: Border.all(color: theme.colorScheme.outlineVariant),
                  ),
                  child: removed
                      ? Icon(
                          Icons.visibility_off_outlined,
                          color: color.onColor,
                          size: 20,
                        )
                      : null,
                ),
                const SizedBox(width: 14),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(name, style: theme.textTheme.bodyLarge),
                      const SizedBox(height: 4),
                      ClipRRect(
                        borderRadius: BorderRadius.circular(4),
                        child: LinearProgressIndicator(
                          value: extracted.share.clamp(0.02, 1),
                          minHeight: 6,
                          color: color.color,
                          backgroundColor:
                              theme.colorScheme.surfaceContainerHighest,
                        ),
                      ),
                    ],
                  ),
                ),
                const SizedBox(width: 14),
                SizedBox(
                  width: 72,
                  child: Text(
                    color.hex,
                    textAlign: TextAlign.end,
                    style: theme.textTheme.bodyMedium?.copyWith(
                      fontFeatures: const [FontFeature.tabularFigures()],
                    ),
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

class _NameDialog extends StatefulWidget {
  const _NameDialog({required this.initial});

  final String initial;

  @override
  State<_NameDialog> createState() => _NameDialogState();
}

class _NameDialogState extends State<_NameDialog> {
  late final _controller = TextEditingController(text: widget.initial);

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return AlertDialog(
      title: const Text('Name this palette'),
      content: TextField(
        controller: _controller,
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
          onPressed: () => Navigator.pop(context, _controller.text),
          child: const Text('Save'),
        ),
      ],
    );
  }
}
