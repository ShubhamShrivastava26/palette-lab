import 'package:material_ui/material_ui.dart';

import '../../core/color/color_names.dart';
import '../../core/color/contrast.dart';
import '../../core/color/rgb.dart';
import '../../shared/rgb_color.dart';

/// Checks which colour pairs are readable as text, with a live pair tester.
class ContrastTab extends StatefulWidget {
  const ContrastTab({super.key, required this.colors});

  final List<Rgb> colors;

  @override
  State<ContrastTab> createState() => _ContrastTabState();
}

class _ContrastTabState extends State<ContrastTab> {
  late Rgb _foreground;
  late Rgb _background;
  bool _readableOnly = false;

  @override
  void initState() {
    super.initState();
    _pickDefaults();
  }

  @override
  void didUpdateWidget(ContrastTab oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (!widget.colors.contains(_foreground) ||
        !widget.colors.contains(_background)) {
      _pickDefaults();
    }
  }

  /// Starts on the best pair, so the first thing people see is a readable one.
  void _pickDefaults() {
    final pairs = allPairs(widget.colors);
    if (pairs.isEmpty) {
      _foreground = _background = widget.colors.first;
    } else {
      _foreground = pairs.first.foreground;
      _background = pairs.first.background;
    }
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final names = ColorNames.describeAll(widget.colors);
    String nameOf(Rgb c) => names[widget.colors.indexOf(c)];
    final pairs = allPairs(widget.colors)
        .where((p) => !_readableOnly || p.rating.passesBodyText)
        .toList();
    final current = ContrastPair(
      foreground: _foreground,
      background: _background,
    );

    return ListView(
      padding: const EdgeInsets.fromLTRB(20, 20, 20, 32),
      children: [
        _Preview(pair: current),
        const SizedBox(height: 20),
        _ColorPicker(
          label: 'Text',
          colors: widget.colors,
          names: names,
          selected: _foreground,
          onSelected: (c) => setState(() => _foreground = c),
        ),
        const SizedBox(height: 12),
        _ColorPicker(
          label: 'Background',
          colors: widget.colors,
          names: names,
          selected: _background,
          onSelected: (c) => setState(() => _background = c),
        ),
        const SizedBox(height: 8),
        Align(
          alignment: Alignment.centerLeft,
          child: TextButton.icon(
            onPressed: () => setState(() {
              final swap = _foreground;
              _foreground = _background;
              _background = swap;
            }),
            icon: const Icon(Icons.swap_vert_rounded),
            label: const Text('Swap'),
          ),
        ),
        const Divider(height: 32),
        Row(
          children: [
            Expanded(
              child: Text('All pairs', style: theme.textTheme.titleMedium),
            ),
            FilterChip(
              label: const Text('Readable only'),
              selected: _readableOnly,
              onSelected: (value) => setState(() => _readableOnly = value),
            ),
          ],
        ),
        const SizedBox(height: 8),
        if (pairs.isEmpty)
          Padding(
            padding: const EdgeInsets.symmetric(vertical: 16),
            child: Text(
              'No pair in this palette is readable as body text. '
              'Try adding a much lighter or darker colour.',
              style: theme.textTheme.bodyMedium?.copyWith(
                color: theme.colorScheme.onSurfaceVariant,
              ),
            ),
          ),
        for (final pair in pairs)
          ListTile(
            contentPadding: EdgeInsets.zero,
            onTap: () => setState(() {
              _foreground = pair.foreground;
              _background = pair.background;
            }),
            leading: _Chip(pair: pair),
            title: Text(
              '${_cap(nameOf(pair.foreground))} on ${nameOf(pair.background)}',
            ),
            subtitle: Text(pair.rating.description),
            trailing: _RatingBadge(pair: pair),
          ),
      ],
    );
  }

  static String _cap(String s) => s[0].toUpperCase() + s.substring(1);
}

class _Preview extends StatelessWidget {
  const _Preview({required this.pair});

  final ContrastPair pair;

  @override
  Widget build(BuildContext context) {
    final text = Theme.of(context).textTheme;
    final fg = pair.foreground.color;
    return AnimatedContainer(
      duration: const Duration(milliseconds: 250),
      curve: Curves.easeOutCubic,
      padding: const EdgeInsets.all(20),
      decoration: BoxDecoration(
        color: pair.background.color,
        borderRadius: BorderRadius.circular(24),
        border: Border.all(color: Theme.of(context).colorScheme.outlineVariant),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            crossAxisAlignment: CrossAxisAlignment.end,
            children: [
              Expanded(
                child: FittedBox(
                  fit: BoxFit.scaleDown,
                  alignment: Alignment.centerLeft,
                  child: Text(
                    pair.ratioLabel,
                    style: text.displaySmall?.copyWith(
                      color: fg,
                      fontWeight: FontWeight.w600,
                    ),
                  ),
                ),
              ),
              const SizedBox(width: 12),
              _RatingBadge(pair: pair),
            ],
          ),
          const SizedBox(height: 12),
          Text('Large heading', style: text.headlineSmall?.copyWith(color: fg)),
          const SizedBox(height: 4),
          Text(
            'Body text at a normal reading size, the way it would sit in a card or a list.',
            style: text.bodyMedium?.copyWith(color: fg),
          ),
          const SizedBox(height: 12),
          Wrap(
            spacing: 16,
            runSpacing: 8,
            children: [
              _Check(label: 'Body text', passed: pair.ratio >= 4.5, color: fg),
              _Check(label: 'Large text', passed: pair.ratio >= 3, color: fg),
            ],
          ),
        ],
      ),
    );
  }
}

class _Check extends StatelessWidget {
  const _Check({
    required this.label,
    required this.passed,
    required this.color,
  });

  final String label;
  final bool passed;
  final Color color;

  @override
  Widget build(BuildContext context) {
    return Row(
      mainAxisSize: MainAxisSize.min,
      children: [
        Icon(
          passed ? Icons.check_circle_rounded : Icons.cancel_outlined,
          size: 18,
          color: color,
        ),
        const SizedBox(width: 6),
        Text(
          label,
          style: Theme.of(context).textTheme.labelLarge?.copyWith(color: color),
        ),
      ],
    );
  }
}

class _ColorPicker extends StatelessWidget {
  const _ColorPicker({
    required this.label,
    required this.colors,
    required this.names,
    required this.selected,
    required this.onSelected,
  });

  final String label;
  final List<Rgb> colors;
  final List<String> names;
  final Rgb selected;
  final ValueChanged<Rgb> onSelected;

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    return Row(
      children: [
        SizedBox(
          width: 96,
          child: Text(label, style: Theme.of(context).textTheme.labelLarge),
        ),
        Expanded(
          child: Wrap(
            spacing: 10,
            runSpacing: 10,
            children: [
              for (var i = 0; i < colors.length; i++)
                Semantics(
                  selected: colors[i] == selected,
                  button: true,
                  label: '$label: ${names[i]}',
                  child: GestureDetector(
                    onTap: () => onSelected(colors[i]),
                    child: AnimatedContainer(
                      duration: const Duration(milliseconds: 180),
                      width: 36,
                      height: 36,
                      decoration: BoxDecoration(
                        color: colors[i].color,
                        shape: BoxShape.circle,
                        border: Border.all(
                          color: colors[i] == selected
                              ? scheme.primary
                              : scheme.outlineVariant,
                          width: colors[i] == selected ? 3 : 1,
                        ),
                      ),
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

class _Chip extends StatelessWidget {
  const _Chip({required this.pair});

  final ContrastPair pair;

  @override
  Widget build(BuildContext context) {
    return Container(
      width: 48,
      height: 48,
      alignment: Alignment.center,
      decoration: BoxDecoration(
        color: pair.background.color,
        borderRadius: BorderRadius.circular(12),
        border: Border.all(color: Theme.of(context).colorScheme.outlineVariant),
      ),
      child: Text(
        'Aa',
        style: TextStyle(
          color: pair.foreground.color,
          fontWeight: FontWeight.w600,
          fontSize: 18,
        ),
      ),
    );
  }
}

class _RatingBadge extends StatelessWidget {
  const _RatingBadge({required this.pair});

  final ContrastPair pair;

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    final (bg, fg) = switch (pair.rating) {
      ContrastRating.aaa ||
      ContrastRating.aa => (scheme.primaryContainer, scheme.onPrimaryContainer),
      ContrastRating.aaLarge => (
        scheme.tertiaryContainer,
        scheme.onTertiaryContainer,
      ),
      ContrastRating.fail => (scheme.errorContainer, scheme.onErrorContainer),
    };
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
      decoration: BoxDecoration(
        color: bg,
        borderRadius: BorderRadius.circular(99),
      ),
      child: Text(
        '${pair.rating.label} · ${pair.ratioLabel}',
        style: Theme.of(context).textTheme.labelMedium?.copyWith(color: fg),
      ),
    );
  }
}
