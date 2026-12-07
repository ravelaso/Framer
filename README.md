# Framer

A small macOS app that adds a solid border to images, for Instagram and similar uses.

Built from the core idea of the FrameOne Capture One plugin, but as a standalone app with its own GUI.

## Features

- Drag & drop one or more images (JPG, PNG, TIFF, HEIC).
- Live preview of the bordered result, with the final output size shown in pixels.
- Fixed border size in pixels (default **250** for Instagram).
- Border color via the system color picker (white, black, or any custom color).
- Optional resize before the border: `None`, `Long edge`, or `Short edge` at a target pixel size — replicates the Capture One recipe "Scale" (default `Long edge 1080`).
- **Per-image settings**: each image keeps its own border, color, and resize values.
- Export a single image with "Save As", or export many into a chosen folder.
- Output files are written as `name_bordered.ext` — originals are never overwritten.

## Build & run

```sh
./build.sh            # build (Debug)
./build.sh Debug run  # build and launch
./build.sh Release    # build release
```

Requires Xcode. The built app lands in `build/<config>/Framer.app`.

## Build for distribution (DMG)

`make-dmg.sh` builds the Release app and packages it into a drag-to-install disk image:

```sh
./make-dmg.sh
# -> dist/Framer.dmg
```

This produces `Framer.dmg` with the app and an `/Applications` shortcut — the classic "drag the icon into Applications" layout.

Manual equivalent (if you prefer to do it by hand):

```sh
./build.sh Release
mkdir -p dist/dmg
cp -R build/Release/Framer.app dist/dmg/
ln -s /Applications dist/dmg/Applications
hdiutil create -volname "Framer" -srcfolder dist/dmg -ov -format UDZO dist/Framer.dmg
```

## Publishing to GitHub

One-time setup, then tag and release:

```sh
gh repo create Framer --public --source . --push

./make-dmg.sh
git tag v1.0.0 && git push --tags
gh release create v1.0.0 dist/Framer.dmg --title "Framer v1.0.0" --notes "First release"
```

You can also attach the `.dmg` manually by dragging it onto the Release page in the browser.

### Gatekeeper note

The app is ad-hoc signed (no paid Apple Developer account), so macOS will show an "unidentified developer" warning the first time it's opened after download. To open it:

- Right-click the app → **Open**, then confirm **Open** in the dialog, or
- Run: `xattr -dr com.apple.quarantine /Applications/Framer.app`

This is a one-time step per install.

## Structure

- `Framer/FramerApp.swift` — SwiftUI app entry point.
- `Framer/ContentView.swift` — GUI (drop zone, per-image list, preview, controls, export).
- `Framer/ImageProcessor.swift` — Core Graphics pipeline (load, resize, draw border, encode).
- `Framer/FrameCalculator.swift` — uniform border calculation.
- `Framer/BorderConfig.swift` — resize + border model.
- `build.sh` — local build/run script.
- `make-dmg.sh` — Release build + DMG packaging.
