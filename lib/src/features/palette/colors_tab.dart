import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

import '../../core/color/rgb.dart';
import '../../data/providers.dart';
import '../../domain/palette.dart';
import '../../shared/copy.dart';
import '../../shared/rgb_color.dart';

/// The palette as tall colour bands. Tap one for its values.
class ColorsTab extends ConsumerWidget {
  const ColorsTab({super.key, required this.palette, required this.editable});

  final Palette palette;
  final bool editable;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final names = palette.colorNames;
    return Hero(
      tag: 'palette-${palette.id}',
      child: Material(
        type: MaterialType.transparency,
        child: Column(
          children: [
            for (var i = 0; i < palette.colors.length; i++)
              Expanded(
                child: _Band(
                  color: palette.colors[i],
                  name: names[i],
                  onTap: () =>
                      _showDetails(context, ref, palette.colors[i], names[i]),
                ),
              ),
          ],
        ),
      ),
    );
  }

  void _showDetails(
    BuildContext context,
    WidgetRef ref,
    Rgb color,
    String name,
  ) {
    final hsl = color.toHsl();
    final values = <(String, String)>[
      ('Hex', color.hex),
      ('RGB', '${color.r}, ${color.g}, ${color.b}'),
      (
        'HSL',
        '${hsl.hue.round()}°, ${(hsl.saturation * 100).round()}%, '
            '${(hsl.lightness * 100).round()}%',
      ),
    ];
    showModalBottomSheet<void>(
      context: context,
      showDragHandle: true,
      builder: (sheetContext) => SafeArea(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            ListTile(
              leading: CircleAvatar(backgroundColor: color.color),
              title: Text(name),
              subtitle: const Text('Tap a value to copy it'),
            ),
            for (final (label, value) in values)
              ListTile(
                title: Text(value),
                subtitle: Text(label),
                trailing: const Icon(Icons.copy_rounded, size: 20),
                onTap: () {
                  Navigator.pop(sheetContext);
                  copyToClipboard(context, value, label: value);
                },
              ),
            if (editable && palette.colors.length > 2)
              ListTile(
                leading: const Icon(Icons.remove_circle_outline),
                title: const Text('Remove from palette'),
                onTap: () {
                  Navigator.pop(sheetContext);
                  ref.read(paletteLibraryProvider.notifier).updateColors(
                    palette.id,
                    [
                      for (final c in palette.colors)
                        if (c != color) c,
                    ],
                  );
                },
              ),
          ],
        ),
      ),
    );
  }
}

class _Band extends StatelessWidget {
  const _Band({required this.color, required this.name, required this.onTap});

  final Rgb color;
  final String name;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final text = Theme.of(context).textTheme;
    final onColor = color.onColor;
    return Material(
      color: color.color,
      child: InkWell(
        onTap: onTap,
        child: Padding(
          padding: const EdgeInsets.symmetric(horizontal: 24),
          child: Row(
            children: [
              Expanded(
                child: Text(
                  name[0].toUpperCase() + name.substring(1),
                  style: text.titleMedium?.copyWith(color: onColor),
                ),
              ),
              Text(
                color.hex,
                style: text.titleSmall?.copyWith(
                  color: onColor,
                  fontFeatures: const [FontFeature.tabularFigures()],
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
