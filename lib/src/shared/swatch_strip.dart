import 'package:material_ui/material_ui.dart';

import '../core/color/rgb.dart';
import 'rgb_color.dart';

/// A row of colours side by side, used as a palette's thumbnail.
class SwatchStrip extends StatelessWidget {
  const SwatchStrip({
    super.key,
    required this.colors,
    this.height = 72,
    this.radius = 0,
  });

  final List<Rgb> colors;
  final double height;
  final double radius;

  @override
  Widget build(BuildContext context) {
    return ClipRRect(
      borderRadius: BorderRadius.circular(radius),
      child: SizedBox(
        height: height,
        child: Row(
          children: [
            for (final c in colors)
              Expanded(
                child: AnimatedContainer(
                  duration: const Duration(milliseconds: 300),
                  curve: Curves.easeOutCubic,
                  color: c.color,
                ),
              ),
          ],
        ),
      ),
    );
  }
}
