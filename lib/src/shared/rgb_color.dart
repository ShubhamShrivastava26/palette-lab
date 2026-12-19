import 'package:material_ui/material_ui.dart';

import '../core/color/contrast.dart';
import '../core/color/rgb.dart';

extension RgbColor on Rgb {
  Color get color => Color(0xFF000000 | value);

  /// Black or white, whichever is more readable on this colour.
  Color get onColor => readableOn(this).color;
}
