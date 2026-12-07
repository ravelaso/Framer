# Framer

A small macOS app that adds a solid border to images, for Instagram and similar uses.

Built from the core idea of the FrameOne Capture One plugin, but as a standalone app with its own GUI.

## Features

- Drag & drop one or more images (JPG, PNG, TIFF, HEIC).
- Live preview of the bordered result.
- Fixed border size in pixels (default **250** for Instagram).
- Border color via the system color picker (white, black, or any custom color).
- Export a single image with "Save As", or export many into a chosen folder.
- Output files are written as `name_bordered.ext` — originals are never overwritten.

## Build & run

```sh
./build.sh            # build (Debug)
./build.sh Debug run  # build and launch
./build.sh Release    # build release
```

Requires Xcode. The built app lands in `build/Debug/Framer.app`.

## Structure

- `Framer/FramerApp.swift` — SwiftUI app entry point.
- `Framer/ContentView.swift` — GUI (drop zone, preview, controls, export).
- `Framer/ImageProcessor.swift` — Core Graphics pipeline (load, draw border, encode).
- `Framer/FrameCalculator.swift` — uniform border calculation.
- `Framer/BorderConfig.swift` — border size + color model.
