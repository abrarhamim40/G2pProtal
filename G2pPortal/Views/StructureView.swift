//
//  G2pPortalApp.swift
//  G2pPortal
//
//  Created by Abrar Hamim on 22/4/26.
//

import SwiftUI
import WebKit

/// Keep only alphanumerics so a value can be safely interpolated into a
/// single-quoted JS string literal passed to `evaluateJavaScript`.
/// PDB IDs and UniProt accessions are alphanumeric, so this is lossless for valid input.
fileprivate func jsAlphanumeric(_ s: String) -> String {
    String(s.unicodeScalars.filter { CharacterSet.alphanumerics.contains($0) })
}

struct StructureView: View {
    @Bindable var viewModel: ProteinViewModel
    @State private var isLoaded = false
    @State private var webViewRef: WKWebView?
    @State private var tappedFeature: ProteinFeature?
    @State private var bandVeryHigh = true
    @State private var bandConfident = true
    @State private var bandLow = true
    @State private var bandVeryLow = true
    @State private var pdbInput = ""
    @State private var currentSource: String = "AlphaFold"

    var body: some View {
        NavigationStack {
            if viewModel.features.isEmpty {
                EmptyStateView(icon: "cube.transparent", title: "No Structure Data",
                               message: "Load a protein from the Search tab to view 3D structure")
            } else {
                ZStack {
                    MolstarWebView(
                        uniprotId: viewModel.uniprotId,
                        isLoaded: $isLoaded,
                        webViewRef: $webViewRef,
                        onResidueTap: handleResidueTap
                    )
                    .ignoresSafeArea()

                    VStack {
                        Spacer()
                        controlPanel
                    }
                }
                .navigationTitle("3D Structure")
                .navigationBarTitleDisplayMode(.inline)
                .sheet(item: $tappedFeature, onDismiss: {
                    webViewRef?.evaluateJavaScript("clearResidueHighlight()")
                }) { feature in
                    ResidueDetailSheet(feature: feature)
                        .presentationDetents([.medium, .large])
                        .presentationDragIndicator(.visible)
                }
                .onChange(of: viewModel.highlightedResidues) { _, _ in
                    focusHighlighted()
                }
                .onChange(of: isLoaded) { _, _ in
                    // When arriving from "Show on 3D", the structure may still be
                    // loading when the highlight is set — focus once it's ready.
                    focusHighlighted()
                }
            }
        }
    }

    private func handleResidueTap(_ resi: Int) {
        guard let feature = viewModel.features.first(where: { $0.residueId == resi }) else { return }
        tappedFeature = feature
    }

    /// Focus the highlighted residue in 3D. Uses `.min()` so the target is
    /// deterministic (a Set has no defined order) and meaningful for a
    /// multi-residue highlight such as a pocket.
    private func focusHighlighted() {
        guard isLoaded, let resi = viewModel.highlightedResidues.min() else { return }
        webViewRef?.evaluateJavaScript("focusResidue(\(resi))")
    }

    private func applyBands() {
        let js = "setPLDDTBands({veryHigh:\(bandVeryHigh),confident:\(bandConfident),low:\(bandLow),veryLow:\(bandVeryLow)})"
        webViewRef?.evaluateJavaScript(js)
    }

    private func loadPDBFromInput() {
        // Restrict to alphanumerics so the value can't break out of the JS
        // string literal in evaluateJavaScript. PDB IDs are alphanumeric.
        let id = jsAlphanumeric(pdbInput)
        guard id.count >= 4 else { return }
        currentSource = "PDB:\(id.uppercased())"
        webViewRef?.evaluateJavaScript("loadPDB('\(id)')")
    }

    private func captureSnapshot() {
        guard let webView = webViewRef else { return }
        let config = WKSnapshotConfiguration()
        config.afterScreenUpdates = true
        webView.takeSnapshot(with: config) { image, _ in
            guard let image else { return }
            UIImageWriteToSavedPhotosAlbum(image, nil, nil, nil)
            UINotificationFeedbackGenerator().notificationOccurred(.success)
        }
    }

    private func bandChip(_ label: String, color: Color, isOn: Binding<Bool>) -> some View {
        Button {
            isOn.wrappedValue.toggle()
            applyBands()
        } label: {
            HStack(spacing: 4) {
                Circle()
                    .fill(color)
                    .frame(width: 8, height: 8)
                    .opacity(isOn.wrappedValue ? 1 : 0.25)
                Text(label)
                    .font(.system(size: 10, weight: .medium))
                    .foregroundStyle(isOn.wrappedValue ? .white : Color.g2pTextMuted)
            }
            .padding(.horizontal, 8)
            .padding(.vertical, 4)
            .background(isOn.wrappedValue ? color.opacity(0.25) : Color.white.opacity(0.05))
            .clipShape(Capsule())
        }
        .buttonStyle(.plain)
    }

    private var controlPanel: some View {
        VStack(spacing: 12) {
            HStack {
                Text(viewModel.geneName)
                    .font(.system(.headline, design: .monospaced))
                    .foregroundStyle(.white)
                Text(currentSource)
                    .font(.system(.caption, design: .monospaced))
                    .foregroundStyle(Color.g2pAccent)
                Spacer()

            }

            if isLoaded {
                HStack(spacing: 6) {
//                    TextField("PDB ID (e.g. 3SO6)", text: $pdbInput)
//                        .textFieldStyle(.roundedBorder)
//                        .font(.system(.caption, design: .monospaced))
//                        .autocorrectionDisabled()
//                        .textInputAutocapitalization(.characters)
//                        .onSubmit { loadPDBFromInput() }
//                    Button("Load") { loadPDBFromInput() }
//                        .font(.caption)
//                        .disabled(pdbInput.trimmingCharacters(in: .whitespaces).count < 4)
//                    Button {
//                        currentSource = "AlphaFold"
//                        let baseId = viewModel.uniprotId.split(separator: "-").first.map(String.init) ?? viewModel.uniprotId
//                        webViewRef?.evaluateJavaScript("loadProtein('\(jsAlphanumeric(baseId))')")
//                    } label: {
//                        Image(systemName: "arrow.uturn.backward")
//                            .font(.caption)
//                    }
//                    .disabled(currentSource == "AlphaFold")
                }

                VStack(alignment: .leading, spacing: 6) {
                    Text("pLDDT Confidence")
                        .font(.caption2)
                        .foregroundStyle(Color.g2pTextMuted)
                    HStack(spacing: 6) {
                        bandChip("Very high", color: Color(red: 0.388, green: 0.4, blue: 0.945), isOn: $bandVeryHigh)
                        bandChip("Confident", color: Color(red: 0.063, green: 0.725, blue: 0.506), isOn: $bandConfident)
                        bandChip("Low", color: Color(red: 0.96, green: 0.62, blue: 0.043), isOn: $bandLow)
                        bandChip("Very low", color: Color(red: 0.937, green: 0.267, blue: 0.267), isOn: $bandVeryLow)
                    }
                }

                HStack(spacing: 16) {
                    Button {
                        webViewRef?.evaluateJavaScript("resetView()")
                    } label: {
                        Label("Reset", systemImage: "arrow.counterclockwise")
                            .font(.caption)
                            .foregroundStyle(Color.g2pAccent)
                    }
                    Button {
                        captureSnapshot()
                    } label: {
                        Label("Snapshot", systemImage: "camera")
                            .font(.caption)
                            .foregroundStyle(Color.g2pAccent)
                    }
                }
            }

            Text("Rotate: drag  |  Zoom: pinch  |  Pan: two-finger drag")
                .font(.caption2)
                .foregroundStyle(Color.g2pTextMuted)
        }
        .padding(16)
        .background(.ultraThinMaterial)
        .clipShape(RoundedRectangle(cornerRadius: 16))
        .padding(16)
    }
}

// MARK: - 3Dmol.js WKWebView Wrapper

struct MolstarWebView: UIViewRepresentable {
    let uniprotId: String
    @Binding var isLoaded: Bool
    @Binding var webViewRef: WKWebView?
    var onResidueTap: ((Int) -> Void)?

    func makeCoordinator() -> Coordinator {
        Coordinator(self)
    }

    func makeUIView(context: Context) -> WKWebView {
        let config = WKWebViewConfiguration()
        config.userContentController.add(context.coordinator, name: "molReady")
        config.userContentController.add(context.coordinator, name: "molLoaded")
        config.userContentController.add(context.coordinator, name: "residueClick")
        config.allowsInlineMediaPlayback = true
        config.preferences.setValue(true, forKey: "allowFileAccessFromFileURLs")

        let webView = WKWebView(frame: .zero, configuration: config)
        webView.isOpaque = false
        webView.backgroundColor = UIColor(red: 0.04, green: 0.055, blue: 0.1, alpha: 1)
        webView.scrollView.isScrollEnabled = false
        webView.scrollView.bounces = false

        context.coordinator.webView = webView

        if let htmlURL = Bundle.main.url(forResource: "molstar-viewer", withExtension: "html") {
            webView.loadFileURL(htmlURL, allowingReadAccessTo: Bundle.main.bundleURL)
        }

        Task { @MainActor in
            self.webViewRef = webView
        }

        return webView
    }

    func updateUIView(_ webView: WKWebView, context: Context) {
        if context.coordinator.viewerReady, context.coordinator.currentUniprotId != uniprotId {
            context.coordinator.loadProtein(uniprotId)
        }
    }

    class Coordinator: NSObject, WKScriptMessageHandler {
        var parent: MolstarWebView
        weak var webView: WKWebView?
        var viewerReady = false
        var currentUniprotId: String?

        init(_ parent: MolstarWebView) {
            self.parent = parent
        }

        func loadProtein(_ uniprotId: String) {
            currentUniprotId = uniprotId
            let baseId = uniprotId.split(separator: "-").first.map(String.init) ?? uniprotId
            webView?.evaluateJavaScript("loadProtein('\(jsAlphanumeric(baseId))')") { _, error in
                if let error {
                    print("[G2P] JS loadProtein error: \(error)")
                }
            }
        }

        nonisolated func userContentController(_ controller: WKUserContentController, didReceive message: WKScriptMessage) {
            Task { @MainActor in
                switch message.name {
                case "molReady":
                    self.viewerReady = true
                    self.loadProtein(self.parent.uniprotId)

                case "molLoaded":
                    if let body = message.body as? [String: Any],
                       let status = body["status"] as? String {
                        if status == "ok" {
                            self.parent.isLoaded = true
                            self.webView?.evaluateJavaScript("colorByPLDDT()")
                        } else {
                            let errMsg = body["message"] as? String ?? "Unknown error"
                            print("[G2P] Structure load error: \(errMsg)")
                        }
                    }

                case "residueClick":
                    if let body = message.body as? [String: Any],
                       let resi = (body["resi"] as? Int) ?? (body["resi"] as? NSNumber)?.intValue {
                        self.parent.onResidueTap?(resi)
                    }

                default:
                    break
                }
            }
        }
    }
}
