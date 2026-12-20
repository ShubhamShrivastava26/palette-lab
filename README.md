<p align="center">
  <img src="docs/icon.png" width="112" alt="Palette Lab icon" />
</p>

<h1 align="center">Palette Lab</h1>

<p align="center">
  Extract a colour palette from any photo, check which colours are readable together,<br/>
  and export the palette as Flutter, SwiftUI or CSS code.
</p>

<p align="center">
  <a href="https://github.com/ShubhamShrivastava26/palette-lab/actions/workflows/ci.yml"><img alt="CI" src="https://github.com/ShubhamShrivastava26/palette-lab/actions/workflows/ci.yml/badge.svg" /></a>
  <img alt="Flutter 3.50" src="https://img.shields.io/badge/Flutter-3.50-02569B?logo=flutter" />
  <img alt="Dart 3.14" src="https://img.shields.io/badge/Dart-3.14-0175C2?logo=dart" />
  <img alt="Platforms" src="https://img.shields.io/badge/platforms-iOS%20%7C%20Android%20%7C%20Web-6B4EFF" />
  <img alt="License: MIT" src="https://img.shields.io/badge/license-MIT-lightgrey" />
</p>

## Overview

Palette Lab is a cross-platform design tool for people who design and code. Pick a photo or a
screenshot and the app finds its dominant colours, shows how much of the image each one covers,
tests every colour pair against WCAG contrast rules, and generates code that pastes straight
into a project.

It runs on iOS, Android and the web from one Flutter codebase. No account, server or API key is
needed, and photos never leave the device.

## Features

- **Photo to palette.** Choose a photo (or take one on a phone) and get 3 to 8 colours, most common first, each with a bar showing its share of the image. Exclude any colour before saving.
- **Contrast checker.** Pick a text and background colour from the palette for a live preview with the WCAG ratio and AA / AAA results. Every pair in the palette is ranked from most to least readable, with a filter for pairs that work as body text.
- **Code export.**
  - Flutter: colour constants, plus a Material `ColorScheme` and `ThemeData` built from the palette
  - SwiftUI: an enum of `Color` constants
  - CSS: custom properties on `:root`
  - Hex: one code per line, for Mesh Studio, Figma or Coolors
- **Readable colour names.** Every colour gets a short name such as "deep teal" or "light amber", used in the UI and as identifiers in exported code (`deepTeal`).
- **Library.** Saved palettes stay on the device, with rename, delete and undo, plus sample palettes to explore before picking a photo.
- **Adaptive UI.** Material 3, light and dark mode, and a two-pane layout on tablets and the web.

## Architecture

```
lib/
├── main.dart
└── src/
    ├── app.dart                  MaterialApp and theme
    ├── core/                     Plain Dart, no Flutter widgets
    │   ├── color/                Rgb and Lab colour types, WCAG contrast, colour names
    │   ├── extraction/           k-means palette extractor, image decoding
    │   └── export/               Flutter, SwiftUI, CSS and hex code generators
    ├── domain/                   Palette model and sample palettes
    ├── data/                     PaletteStore (shared_preferences) and Riverpod providers
    ├── features/
    │   ├── library/              Home: start card, saved and sample palettes
    │   ├── extract/              Photo to palette, with its own controller
    │   └── palette/              Colours, Contrast and Export tabs
    └── shared/                   Small widgets and helpers
```

- **Framework-free core.** Colour maths, clustering and code generation live in `core/` as plain Dart with no widget dependencies, which keeps them fast to test and easy to reuse.
- **State with Riverpod.** `PaletteLibrary` is an `AsyncNotifier` over the saved palettes. `ExtractController` is an auto-disposed family notifier per picked image that re-runs extraction when the colour count changes.
- **Storage behind an interface.** Palettes are saved as JSON through `shared_preferences`, behind a `PaletteStore` interface. Tests use an in-memory store, and sync could be added later without touching the UI.
- **Minimal dependencies.** `flutter_riverpod`, `image_picker` and `shared_preferences`. The colour science and clustering are written from scratch.

## Engineering notes

### Palette extraction

1. The picked image is decoded at about 128 pixels on its long side with `dart:ui`, which is plenty for a palette and keeps the maths fast.
2. Identical pixels are collapsed into weighted points, so flat graphics and screenshots cluster quickly and exactly.
3. Points are converted to **CIELAB**, a colour space where straight-line distance roughly matches perceived difference. Clustering there instead of in RGB stops a palette from ending up with three near-identical greens and no accent colour.
4. **k-means** groups the points, seeded with **k-means++** using a fixed seed, so the same photo always produces the same palette.
5. Clusters that remain perceptually close (ΔE below 10) are merged, and the result is sorted by coverage.

Clustering runs in a background isolate with `compute`, so the UI stays smooth while the colour
count slider moves.

### Contrast

Contrast follows the WCAG 2.x formula: relative luminance is computed from linearised sRGB, and
the ratio is `(lighter + 0.05) / (darker + 0.05)`. Pairs are rated AAA (7:1 and above), AA
(4.5:1), AA Large (3:1) or Fail.

### Theme generation

For the Flutter `ColorScheme`, the lightest colour becomes the surface and the darkest becomes
the text on it. Primary and secondary are the most saturated remaining colours that still stand
out from the surface, and each gets black or white "on" text, whichever has more contrast.

## Getting started

Requirements: Flutter 3.50 or later.

```sh
git clone https://github.com/ShubhamShrivastava26/palette-lab.git
cd palette-lab
flutter pub get
flutter run            # pick a device, or add -d chrome for the web
```

## Testing

```sh
flutter test
```

40 tests cover the colour maths (hex parsing, luminance, Lab round trips), WCAG ratios against
published values, the extractor (exact colours, noise, merging, transparency, determinism),
colour naming, every export format, the palette library, and two widget flows: picking an image
through to a saved palette, and checking and exporting a sample palette. GitHub Actions runs
formatting, static analysis, the tests and a web build on every pull request.

## Roadmap

- Screenshots and a short screen recording in this README
- Edit a colour's hex value and reorder colours in a saved palette
- Send a palette straight to Mesh Studio with a share link
- Optional sync between devices

## Related projects

Palette Lab is one of three design tools, one per platform:

- [**Mesh Studio**](https://github.com/ShubhamShrivastava26/mesh-studio) (iOS, SwiftUI): mesh gradients. Palette Lab's hex export pastes straight into it.
- **Palette Lab** (Flutter): colour palettes and contrast checking
- [**Motion Lab**](https://github.com/ShubhamShrivastava26/motion-lab) (Android, Jetpack Compose): spring and tween animation tuning

## License

Released under the MIT License. See [LICENSE](LICENSE). Copyright (c) 2026 Kumar Shubham.
