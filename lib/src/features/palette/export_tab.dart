import 'package:material_ui/material_ui.dart';

import '../../core/export/code_exporter.dart';
import '../../domain/palette.dart';
import '../../shared/copy.dart';

/// Shows the palette as ready-to-paste code in a few formats.
class ExportTab extends StatefulWidget {
  const ExportTab({super.key, required this.palette});

  final Palette palette;

  @override
  State<ExportTab> createState() => _ExportTabState();
}

class _ExportTabState extends State<ExportTab> {
  ExportFormat _format = ExportFormat.flutter;

  static const _hints = {
    ExportFormat.flutter:
        'Colour constants plus a Material ColorScheme and ThemeData.',
    ExportFormat.swiftUI: 'A SwiftUI enum of Color constants.',
    ExportFormat.css: 'CSS custom properties for :root.',
    ExportFormat.hex:
        'One hex code per line. Paste it into Mesh Studio, Figma or Coolors.',
  };

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final code = CodeExporter.export(
      _format,
      paletteName: widget.palette.name,
      colors: widget.palette.colors,
    );
    return ListView(
      padding: const EdgeInsets.fromLTRB(20, 20, 20, 32),
      children: [
        SingleChildScrollView(
          scrollDirection: Axis.horizontal,
          child: SegmentedButton<ExportFormat>(
            segments: [
              for (final format in ExportFormat.values)
                ButtonSegment(value: format, label: Text(format.label)),
            ],
            selected: {_format},
            showSelectedIcon: false,
            onSelectionChanged: (selection) =>
                setState(() => _format = selection.first),
          ),
        ),
        const SizedBox(height: 12),
        Text(
          _hints[_format]!,
          style: theme.textTheme.bodySmall?.copyWith(
            color: theme.colorScheme.onSurfaceVariant,
          ),
        ),
        const SizedBox(height: 12),
        Container(
          decoration: BoxDecoration(
            color: theme.colorScheme.surfaceContainerHighest,
            borderRadius: BorderRadius.circular(16),
          ),
          child: Stack(
            children: [
              SingleChildScrollView(
                scrollDirection: Axis.horizontal,
                padding: const EdgeInsets.fromLTRB(16, 16, 56, 16),
                child: SelectableText(
                  code,
                  style: const TextStyle(
                    fontFamily: 'monospace',
                    fontSize: 13,
                    height: 1.5,
                  ),
                ),
              ),
              Positioned(
                top: 4,
                right: 4,
                child: IconButton(
                  tooltip: 'Copy code',
                  icon: const Icon(Icons.copy_rounded),
                  onPressed: () => copyToClipboard(
                    context,
                    code,
                    label: '${_format.label} code',
                  ),
                ),
              ),
            ],
          ),
        ),
      ],
    );
  }
}
