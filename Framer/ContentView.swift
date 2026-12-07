import SwiftUI
import AppKit
import UniformTypeIdentifiers

struct ContentView: View {
    @State private var imageURLs: [URL] = []
    @State private var selectedIndex: Int = 0
    @State private var borderPx: Double = 250.0
    @State private var borderColor: Color = .white
    @State private var resizeMode: ResizeMode = .longEdge
    @State private var resizePixels: Double = 1080
    @State private var isTargeted = false
    @State private var statusMessage: String = ""
    @State private var outputLabel: String = ""
    @State private var previewImage: NSImage?
    @State private var previewGeneration = 0

    private var resizeConfig: ResizeConfig {
        ResizeConfig(mode: resizeMode, pixels: resizePixels)
    }

    var body: some View {
        HStack(spacing: 0) {
            sidebar
            Divider()
            previewAndControls
        }
        .frame(minWidth: 820, minHeight: 560)
        .onChange(of: borderPx) { _, _ in updatePreview() }
        .onChange(of: borderColor) { _, _ in updatePreview() }
        .onChange(of: resizeMode) { _, _ in updatePreview() }
        .onChange(of: resizePixels) { _, _ in updatePreview() }
    }

    // MARK: - Sidebar

    private var sidebar: some View {
        VStack(alignment: .leading, spacing: 16) {
            VStack(alignment: .leading, spacing: 4) {
                Text("Framer")
                    .font(.system(size: 32, weight: .bold))
                Text("White borders for Instagram")
                    .font(.callout)
                    .foregroundColor(.secondary)
            }

            dropZone

            if !imageURLs.isEmpty {
                Text("\(imageURLs.count) image\(imageURLs.count == 1 ? "" : "s")")
                    .font(.subheadline)
                    .foregroundColor(.secondary)

                ScrollView {
                    VStack(spacing: 6) {
                        ForEach(imageURLs.indices, id: \.self) { i in
                            Button {
                                selectedIndex = i
                                updatePreview()
                            } label: {
                                HStack {
                                    Text(imageURLs[i].lastPathComponent)
                                        .lineLimit(1)
                                    Spacer()
                                    if i == selectedIndex {
                                        Image(systemName: "checkmark")
                                            .foregroundColor(.accentColor)
                                    }
                                }
                                .padding(6)
                                .background(i == selectedIndex ? Color.accentColor.opacity(0.15) : Color.clear)
                                .cornerRadius(6)
                            }
                            .buttonStyle(.plain)
                        }
                    }
                }
            }

            Spacer()
        }
        .padding()
        .frame(width: 300)
    }

    private var dropZone: some View {
        RoundedRectangle(cornerRadius: 12)
            .strokeBorder(style: StrokeStyle(lineWidth: 2, dash: [6]))
            .foregroundColor(isTargeted ? .accentColor : .secondary)
            .background(
                RoundedRectangle(cornerRadius: 12)
                    .fill(isTargeted ? Color.accentColor.opacity(0.1) : Color.gray.opacity(0.05))
            )
            .frame(height: 120)
            .overlay(
                VStack(spacing: 6) {
                    Image(systemName: "photo.on.rectangle.angled")
                        .font(.system(size: 28))
                    Text(isTargeted ? "Drop it!" : "Drop images here")
                        .font(.headline)
                }
                .foregroundColor(isTargeted ? .accentColor : .secondary)
            )
            .onDrop(of: [UTType.fileURL.identifier], isTargeted: $isTargeted) { providers in
                handleDrop(providers: providers)
            }
    }

    // MARK: - Preview + Controls

    private var previewAndControls: some View {
        VStack(spacing: 16) {
            Group {
                if let img = previewImage {
                    Image(nsImage: img)
                        .resizable()
                        .aspectRatio(contentMode: .fit)
                } else {
                    VStack(spacing: 8) {
                        Image(systemName: "photo")
                            .font(.system(size: 48))
                            .foregroundColor(.secondary)
                        Text("No image selected")
                            .foregroundColor(.secondary)
                    }
                }
            }
            .frame(maxWidth: .infinity, maxHeight: .infinity)
            .background(Color.black.opacity(0.04))
            .clipShape(RoundedRectangle(cornerRadius: 8))
            .overlay(alignment: .bottomTrailing) {
                if !outputLabel.isEmpty {
                    Text(outputLabel)
                        .font(.caption.monospacedDigit())
                        .padding(6)
                        .background(.ultraThinMaterial)
                        .cornerRadius(6)
                        .padding(8)
                }
            }

            controls

            if !statusMessage.isEmpty {
                Text(statusMessage)
                    .font(.footnote)
                    .foregroundColor(.secondary)
            }
        }
        .padding()
    }

    private var controls: some View {
        VStack(alignment: .leading, spacing: 12) {
            HStack {
                Text("Border (px)")
                    .font(.subheadline)
                Spacer()
                TextField("", value: $borderPx, format: .number)
                    .textFieldStyle(.roundedBorder)
                    .frame(width: 80)
                    .multilineTextAlignment(.trailing)
                Stepper("", value: $borderPx, in: 0...2000, step: 10)
                    .labelsHidden()
            }

            HStack {
                Text("Resize")
                    .font(.subheadline)
                Spacer()
                Picker("", selection: $resizeMode) {
                    ForEach(ResizeMode.allCases) { mode in
                        Text(mode.label).tag(mode)
                    }
                }
                .labelsHidden()
                .frame(width: 120)
                if resizeMode != .none {
                    TextField("", value: $resizePixels, format: .number)
                        .textFieldStyle(.roundedBorder)
                        .frame(width: 80)
                        .multilineTextAlignment(.trailing)
                    Text("px")
                        .foregroundColor(.secondary)
                }
            }

            HStack {
                Text("Color")
                    .font(.subheadline)
                Spacer()
                ColorPicker("", selection: $borderColor, supportsOpacity: false)
                    .labelsHidden()
                Button("White") { borderColor = .white }
                Button("Black") { borderColor = .black }
            }

            Button {
                export()
            } label: {
                Text("Export")
                    .frame(maxWidth: .infinity)
            }
            .buttonStyle(.borderedProminent)
            .disabled(imageURLs.isEmpty)
        }
        .frame(maxWidth: 440)
    }

    // MARK: - Actions

    private func handleDrop(providers: [NSItemProvider]) -> Bool {
        for provider in providers {
            if provider.hasItemConformingToTypeIdentifier(UTType.fileURL.identifier) {
                provider.loadItem(forTypeIdentifier: UTType.fileURL.identifier, options: nil) { item, _ in
                    if let data = item as? Data,
                       let url = URL(dataRepresentation: data, relativeTo: nil) {
                        DispatchQueue.main.async {
                            addImage(url)
                        }
                    }
                }
            }
        }
        return true
    }

    private func addImage(_ url: URL) {
        guard isImage(url) else { return }
        if !imageURLs.contains(url) {
            imageURLs.append(url)
        }
        selectedIndex = imageURLs.count - 1
        updatePreview()
    }

    private func isImage(_ url: URL) -> Bool {
        ["jpg", "jpeg", "png", "tif", "tiff", "heic"].contains(url.pathExtension.lowercased())
    }

    private func updatePreview() {
        guard selectedIndex >= 0, selectedIndex < imageURLs.count else {
            previewImage = nil
            outputLabel = ""
            return
        }
        let url = imageURLs[selectedIndex]
        let px = Int(borderPx.rounded())
        let hex = hexString(from: borderColor)
        let resize = resizeConfig

        previewGeneration += 1
        let generation = previewGeneration

        DispatchQueue.global(qos: .userInitiated).async {
            let sourceSize = ImageProcessor.pixelSize(at: url)
            let img = try? ImageProcessor.borderedImage(from: url, resize: resize, borderPx: px, colorHex: hex)
            let label: String
            if let s = sourceSize {
                let f = ImageProcessor.finalSize(sourceWidth: s.width, sourceHeight: s.height, resize: resize, borderPx: px)
                label = "\(f.width) × \(f.height) px"
            } else {
                label = ""
            }

            DispatchQueue.main.async {
                if generation == previewGeneration {
                    previewImage = img
                    outputLabel = label
                }
            }
        }
    }

    private func export() {
        guard !imageURLs.isEmpty else { return }
        let px = Int(borderPx.rounded())
        let hex = hexString(from: borderColor)
        let resize = resizeConfig

        if imageURLs.count == 1 {
            let panel = NSSavePanel()
            panel.title = "Export Bordered Image"
            panel.nameFieldStringValue = ImageProcessor.borderedURL(for: imageURLs[0]).lastPathComponent
            panel.allowedContentTypes = [.jpeg, .png, .tiff]
            if panel.runModal() == .OK, let dest = panel.url {
                do {
                    try ImageProcessor.processImage(at: imageURLs[0], resize: resize, borderPx: px, colorHex: hex, to: dest)
                    statusMessage = "Exported \(dest.lastPathComponent)"
                } catch {
                    statusMessage = "Error: \(error.localizedDescription)"
                }
            }
        } else {
            let panel = NSOpenPanel()
            panel.title = "Choose Output Folder"
            panel.canChooseDirectories = true
            panel.canChooseFiles = false
            panel.canCreateDirectories = true
            panel.prompt = "Export"
            if panel.runModal() == .OK, let dir = panel.url {
                var exported = 0
                for url in imageURLs {
                    let dest = dir.appendingPathComponent(ImageProcessor.borderedURL(for: url).lastPathComponent)
                    do {
                        try ImageProcessor.processImage(at: url, resize: resize, borderPx: px, colorHex: hex, to: dest)
                        exported += 1
                    } catch {
                        continue
                    }
                }
                statusMessage = "Exported \(exported) of \(imageURLs.count) images"
            }
        }
    }

    private func hexString(from color: Color) -> String {
        let ns = NSColor(color)
        guard let rgb = ns.usingColorSpace(.sRGB) else { return "#FFFFFF" }
        let r = Int(round(rgb.redComponent * 255))
        let g = Int(round(rgb.greenComponent * 255))
        let b = Int(round(rgb.blueComponent * 255))
        return String(format: "#%02X%02X%02X", r, g, b)
    }
}
