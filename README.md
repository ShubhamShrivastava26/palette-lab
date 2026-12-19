<p align="center">
  <img src="docs/icon.png" width="112" alt="Palette Lab icon">
</p>

<h1 align="center">Palette Lab</h1>

<p align="center">
  Turn a photo into a colour palette, check which colours are readable together, and copy the palette as Flutter, SwiftUI or CSS code.
</p>

<p align="center">
  <img alt="Flutter" src="https://img.shields.io/badge/Flutter-3.50-02569B?logo=flutter">
  <img alt="Dart" src="https://img.shields.io/badge/Dart-3.14-0175C2?logo=dart">
  <img alt="Platforms" src="https://img.shields.io/badge/platforms-iOS%20%7C%20Android%20%7C%20Web-6B4EFF">
</p>

Palette Lab is a small design tool for people who design and code. Pick a photo or a screenshot and the app finds its main colours, shows how much of the image each one covers, tests every colour pair against WCAG contrast rules, and writes code you can paste straight into a project.

It is one of three design tools I'm building, one per platform: [Mesh Studio](https://github.com/ShubhamShrivastava26/mesh-studio) for iOS, Palette Lab for Flutter, and Motion Lab for Android. Palette Lab's hex export pastes straight into Mesh Studio.

## Features

- **Photo to palette.** Choose a photo (or take one on a phone) and get 3 to 8 colours, most common first, each with a bar showing its share of the image. Tap a colour to leave it out before saving.
- **Contrast checker.** Pick any text and background colour from the palette for a live preview with the WCAG ratio and AA / AAA results. Below it, every pair in the palette is ranked from most to least readable, with a filter for pairs that work as body text.
- **Code export.**
  - Flutter: colour constants, plus a Material `ColorScheme` and `ThemeData` built from the palette.
  - SwiftUI: an enum of `Color` constants.
  - CSS: custom properties on `:root`.
  - Hex: one code per line, for Mesh Studio, Figma or Coolors.
- **Readable colour names.** Every colour gets a short name such as "deep teal" or "light amber". The names show in the UI and become identifiers in the exported code (`deepTeal`).
- **Library.** Saved palettes stay on the device, with rename, delete and undo, plus a few sample palettes to explore before picking a photo.
- **Adaptive UI.** Material 3, light and dark mode, and a two-pane layout on tablets and the web.

No account, server or API key is needed. Photos never leave the device.

## How it works

### Finding the palette

1. The picked image is decoded at about 128 pixels on its long side with `dart:ui`, which is plenty for a palette and keeps the maths fast.
2. Identical pixels are collapsed into weighted points, so flat graphics and screenshots cluster quickly and exactly.
3. The points are converted to **CIELAB**, a colour space where straight-line distance roughly matches how different two colours look. Clustering there, instead of in RGB, stops a palette from ending up with three near-identical greens and no accent colour.
4. **k-means** groups the points, starting from **k-means++** centres picked with a fixed seed, so the same photo always gives the same palette.
5. Clusters that still look alike (closer than ΔE 10) are merged, and the result is sorted by how much of the image each colour covers.

The clustering runs in a background isolate with `compute`, so the UI stays smooth while the slider changes the colour count.

### Checking contrast

Contrast uses the WCAG 2.x formula: each colour's relative luminance is worked out from linearised sRGB, and the ratio is `(lighter + 0.05) / (darker + 0.05)`. Pairs are rated AAA (7:1 and up), AA (4.5:1), AA Large (3:1) or Fail.

### Building a theme

For the Flutter `ColorScheme`, the lightest colour becomes the surface and the darkest becomes the text on it. Primary and secondary are the most colourful remaining colours that still stand out from the surface, and each gets black or white "on" text, whichever reads better.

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

- **State:** [Riverpod](https://riverpod.dev). `PaletteLibrary` is an `AsyncNotifier` over the saved palettes, and `ExtractController` is an auto-disposed family notifier per picked image that re-runs extraction when the colour count changes.
- **Storage:** palettes are saved as JSON through `shared_preferences`, behind a `PaletteStore` interface. Tests use an in-memory store, and cloud sync could be added later without touching the UI.
- **Packages:** `flutter_riverpod`, `image_picker` and `shared_preferences`. The colour maths, clustering and code generation are written from scratch.

## Running it

Palette Lab needs Flutter 3.50 or later.

```sh
git clone https://github.com/ShubhamShrivastava26/palette-lab.git
cd palette-lab
flutter pub get
flutter run            # pick a device, or add -d chrome for the web
```

## Tests

```sh
flutter test
```

40 tests cover the colour maths (hex parsing, luminance, Lab round trips), WCAG ratios against published values, the extractor (exact colours, noise, merging, transparency, determinism), colour naming, every export format, the palette library, and two widget flows: picking an image through to a saved palette, and checking and exporting a sample palette. GitHub Actions runs formatting, analysis, the tests and a web build on every pull request.

## Roadmap

- Edit a colour's hex value and reorder colours in a saved palette
- Export a palette straight into Mesh Studio with a share link
- Optional sync between devices
- Screenshots and a short screen recording in this README
