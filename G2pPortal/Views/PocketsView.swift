//
//  G2pPortalApp.swift
//  G2pPortal
//
//  Created by Abrar Hamim on 22/4/26.
//

import SwiftUI

struct PocketsView: View {
    @Bindable var viewModel: ProteinViewModel
    @State private var showFpocket = true

    var body: some View {
        NavigationStack {
            if viewModel.features.isEmpty {
                EmptyStateView(icon: "pill", title: "No Pocket Data",
                               message: "Load a protein from the Search tab to view druggable pockets")
            } else {
                ScrollView {
                    VStack(spacing: 16) {
                        predictorPicker
                        pocketList
                    }
                    .padding(16)
                }
                .background(Color.g2pBg)
                .navigationTitle("Druggable Pockets")
                .navigationBarTitleDisplayMode(.inline)
            }
        }
    }

    private var predictorPicker: some View {
        Picker("Predictor", selection: $showFpocket) {
            Text("fpocket").tag(true)
            Text("p2rank").tag(false)
        }
        .pickerStyle(.segmented)
    }

    private var currentPockets: [ProteinViewModel.PocketInfo] {
        showFpocket ? viewModel.fpocketInfos : viewModel.p2rankPocketInfos
    }

    @ViewBuilder
    private var pocketList: some View {
        if currentPockets.isEmpty {
            VStack(spacing: 12) {
                Image(systemName: "xmark.circle")
                    .font(.largeTitle)
                    .foregroundStyle(Color.g2pTextMuted.opacity(0.5))
                Text("No pockets predicted by \(showFpocket ? "fpocket" : "p2rank")")
                    .font(.subheadline)
                    .foregroundStyle(Color.g2pTextMuted)
            }
            .frame(maxWidth: .infinity)
            .padding(.top, 40)
        } else {
            Text("\(currentPockets.count) pockets found")
                .font(.subheadline)
                .foregroundStyle(Color.g2pTextMuted)
                .frame(maxWidth: .infinity, alignment: .leading)

            ForEach(currentPockets) { pocket in
                pocketCard(pocket)
            }
        }
    }

    private func pocketCard(_ pocket: ProteinViewModel.PocketInfo) -> some View {
        VStack(alignment: .leading, spacing: 12) {
            HStack {
                Text("Pocket \(pocket.pocketNumber)")
                    .font(.system(.headline, design: .monospaced))
                    .foregroundStyle(.white)
                Spacer()
                Text(String(format: "%.4f", pocket.druggabilityScore))
                    .font(.system(.subheadline, design: .monospaced, weight: .bold))
                    .foregroundStyle(druggabilityColor(pocket.druggabilityScore))
            }

            // Druggability bar
            GeometryReader { geo in
                ZStack(alignment: .leading) {
                    RoundedRectangle(cornerRadius: 4)
                        .fill(Color.g2pElevated)
                    RoundedRectangle(cornerRadius: 4)
                        .fill(
                            LinearGradient(
                                colors: [.g2pSuccess, .g2pWarning, .g2pDanger],
                                startPoint: .leading, endPoint: .trailing
                            )
                        )
                        .frame(width: geo.size.width * min(CGFloat(pocket.druggabilityScore), 1.0))
                }
            }
            .frame(height: 8)

            LazyVGrid(columns: [GridItem(.flexible()), GridItem(.flexible())], spacing: 8) {
                infoItem("Residues", "\(pocket.residueIds.count)")
                infoItem("Range", pocket.residueRange)
                if let vol = pocket.volume {
                    infoItem("Volume", String(format: "%.1f \u{00C5}\u{00B3}", vol))
                }
                if let plddt = pocket.meanPLDDT {
                    infoItem("Mean pLDDT", String(format: "%.1f", plddt))
                }
            }

            HStack(spacing: 12) {
                Button {
                    UIImpactFeedbackGenerator(style: .light).impactOccurred()
                    viewModel.navigateToSequence(highlighting: pocket.residueIds)
                } label: {
                    Label("Show on Sequence", systemImage: "chart.bar.xaxis")
                        .font(.caption)
                        .foregroundStyle(Color.g2pAccent)
                        .padding(.horizontal, 12)
                        .padding(.vertical, 8)
                        .background(Color.g2pAccent.opacity(0.15))
                        .clipShape(RoundedRectangle(cornerRadius: 8))
                }

                Button {
                    UIImpactFeedbackGenerator(style: .light).impactOccurred()
                    viewModel.navigateToStructure(highlighting: pocket.residueIds)
                } label: {
                    Label("Show on 3D", systemImage: "cube")
                        .font(.caption)
                        .foregroundStyle(Color.g2pPurple)
                        .padding(.horizontal, 12)
                        .padding(.vertical, 8)
                        .background(Color.g2pPurple.opacity(0.15))
                        .clipShape(RoundedRectangle(cornerRadius: 8))
                }
            }
        }
        .padding(16)
        .background(Color.g2pCard)
        .clipShape(RoundedRectangle(cornerRadius: 12))
    }

    private func infoItem(_ label: String, _ value: String) -> some View {
        VStack(alignment: .leading, spacing: 2) {
            Text(label)
                .font(.caption2)
                .foregroundStyle(Color.g2pTextMuted)
            Text(value)
                .font(.system(.caption, design: .monospaced, weight: .medium))
                .foregroundStyle(.white)
        }
    }

    private func druggabilityColor(_ score: Double) -> Color {
        if score >= 0.5 { return .g2pSuccess }
        if score >= 0.2 { return .g2pWarning }
        return .g2pTextMuted
    }
}
