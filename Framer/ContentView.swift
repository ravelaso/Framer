import SwiftUI
import AppKit
import UniformTypeIdentifiers

struct FramedImage: Identifiable {
    let id = UUID()
    let url: URL
    var borderPx: Double = 250.0
    var borderColor: Color = .white
    var resizeMode: ResizeMode = .longEdge
    var resizePixels: Double = 1080

    var resizeConfig: ResizeConfig {
        ResizeConfig(mode: resizeMode, pixels: resizePixels)
    }
}

struct ContentView: View {
    @State private var images: [FramedImage] = []
    @State private var selectedIndex: Int = 0
    @State private var isTargeted = false
    @State private var statusMessage: String = ""
    @State private var outputLabel: String = ""
    @State private var previewImage: NSImage?
    @State private var previewGeneration = 0

    var body: some View {
        HStack(spacing: 0) {
            sidebar
            Divider()
            previewAndControls
        }
        .frame(minWidth: 820, minHeight: 560)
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

            if !images.isEmpty {
                Text("\(images.count) image\(images.count == 1 ? "" : "s")")
                    .font(.subheadline)
                    .foregroundColor(.secondary)

                ScrollView {
                    VStack(spacing: 6) {
                        ForEach(images.indices, id: \.self) { i in
                            Button {
                                selectedIndex = i
                                updatePreview()
                            } label: {
                                HStack {
                                    VStack(alignment: .leading, spacing: 1) {
                                        Text(images[i].url.lastPathComponent)
                                            .lineLimit(1)
                                        Text("\(Int(images[i].borderPx.rounded())) px")
                                            .font(.caption)
                                            .foregroundColor(.secondary)
                                    }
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
                TextField("", value: borderPxBinding, format: .number)
                    .textFieldStyle(.roundedBorder)
                    .frame(width: 80)
                    .multilineTextAlignment(.trailing)
                Stepper("", value: borderPxBinding, in: 0...2000, step: 10)
                    .labelsHidden()
            }

            HStack {
                Text("Resize")
                    .font(.subheadline)
                Spacer()
                Picker("", selection: resizeModeBinding) {
                    ForEach(ResizeMode.allCases) { mode in
                        Text(mode.label).tag(mode)
                    }
                }
                .labelsHidden()
                .frame(width: 120)
                if selectedResizeMode != .none {
                    TextField("", value: resizePixelsBinding, format: .number)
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
                ColorPicker("", selection: borderColorBinding, supportsOpacity: false)
                    .labelsHidden()
                Button("White") { mutateSelected { $0.borderColor = .white } }
                Button("Black") { mutateSelected { $0.borderColor = .black } }
            }

            Button {
                export()
            } label: {
                Text("Export")
                    .frame(maxWidth: .infinity)
            }
            .buttonStyle(.borderedProminent)
            .disabled(images.isEmpty)
        }
        .frame(maxWidth: 440)
    }

    // MARK: - Bindings (per selected image)

    private var selectedImage: FramedImage? {
        images.indices.contains(selectedIndex) ? images[selectedIndex] : nil
    }

    private var selectedResizeMode: ResizeMode {
        selectedImage?.resizeMode ?? .longEdge
    }

    private var borderPxBinding: Binding<Double> {
        Binding(
            get: { selectedImage?.borderPx ?? 250.0 },
            set: { newValue in mutateSelected { $0.borderPx = newValue } }
        )
    }

    private var borderColorBinding: Binding<Color> {
        Binding(
            get: { selectedImage?.borderColor ?? .white },
            set: { newValue in mutateSelected { $0.borderColor = newValue } }
        )
    }

    private var resizeModeBinding: Binding<ResizeMode> {
        Binding(
            get: { selectedImage?.resizeMode ?? .longEdge },
            set: { newValue in mutateSelected { $0.resizeMode = newValue } }
        )
    }

    private var resizePixelsBinding: Binding<Double> {
        Binding(
            get: { selectedImage?.resizePixels ?? 1080 },
            set: { newValue in mutateSelected { $0.resizePixels = newValue } }
        )
    }

    private func mutateSelected(_ change: (inout FramedImage) -> Void) {
        guard images.indices.contains(selectedIndex) else { return }
        change(&images[selectedIndex])
        updatePreview()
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
        if !images.contains(where: { $0.url == url }) {
            images.append(FramedImage(url: url))
        }
        selectedIndex = images.count - 1
        updatePreview()
    }

    private func isImage(_ url: URL) -> Bool {
        ["jpg", "jpeg", "png", "tif", "tiff", "heic"].contains(url.pathExtension.lowercased())
    }

    private func updatePreview() {
        guard let item = selectedImage else {
            previewImage = nil
            outputLabel = ""
            return
        }
        let px = Int(item.borderPx.rounded())
        let hex = hexString(from: item.borderColor)
        let resize = item.resizeConfig

        previewGeneration += 1
        let generation = previewGeneration

        DispatchQueue.global(qos: .userInitiated).async {
            let sourceSize = ImageProcessor.pixelSize(at: item.url)
            let img = try? ImageProcessor.borderedImage(from: item.url, resize: resize, borderPx: px, colorHex: hex)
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
        guard !images.isEmpty else { return }

        if images.count == 1 {
            let item = images[0]
            let panel = NSSavePanel()
            panel.title = "Export Bordered Image"
            panel.nameFieldStringValue = ImageProcessor.borderedURL(for: item.url).lastPathComponent
            panel.allowedContentTypes = [.jpeg, .png, .tiff]
            if panel.runModal() == .OK, let dest = panel.url {
                do {
                    try ImageProcessor.processImage(
                        at: item.url,
                        resize: item.resizeConfig,
                        borderPx: Int(item.borderPx.rounded()),
                        colorHex: hexString(from: item.borderColor),
                        to: dest
                    )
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
                for item in images {
                    let dest = dir.appendingPathComponent(ImageProcessor.borderedURL(for: item.url).lastPathComponent)
                    do {
                        try ImageProcessor.processImage(
                            at: item.url,
                            resize: item.resizeConfig,
                            borderPx: Int(item.borderPx.rounded()),
                            colorHex: hexString(from: item.borderColor),
                            to: dest
                        )
                        exported += 1
                    } catch {
                        continue
                    }
                }
                statusMessage = "Exported \(exported) of \(images.count) images"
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
