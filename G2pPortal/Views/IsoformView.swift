//
//  G2pPortalApp.swift
//  G2pPortal
//
//  Created by Abrar Hamim on 22/4/26.
//

import SwiftUI

struct IsoformView: View {
    @Bindable var viewModel: ProteinViewModel
    @State private var selectedAlternative: String?

    var body: some View {
        NavigationStack {
            if viewModel.isoformMappings.isEmpty {
                EmptyStateView(icon: "rectangle.split.3x1", title: "No Isoform Data",
                               message: "Load a protein from the Search tab to view isoform mappings")
            } else {
                ScrollView {
                    VStack(spacing: 16) {
                        isoformCards
                        alignmentSection
                    }
                    .padding(16)
                }
                .background(Color.g2pBg)
                .navigationTitle("Isoforms & Structure")
                .navigationBarTitleDisplayMode(.inline)
            }
        }
        // A new protein clears viewModel.alignment; reset the local picker
        // selection too so it doesn't show a stale/leftover isoform.
        .onChange(of: viewModel.uniprotId) { _, _ in
            selectedAlternative = nil
        }
    }

    // MARK: - Isoform Cards

    private var isoformCards: some View {
        VStack(alignment: .leading, spacing: 12) {
            Text("Isoform Mappings (\(viewModel.isoformMappings.count))")
                .font(.headline)
                .foregroundStyle(.white)

            ForEach(viewModel.isoformMappings) { mapping in
                isoformCard(mapping)
            }
        }
    }

    private func isoformCard(_ mapping: IsoformMapping) -> some View {
        HStack(spacing: 0) {
            Rectangle()
                .fill(mapping.isCanonical ? Color.g2pSuccess : Color.g2pAccent)
                .frame(width: 4)

            VStack(alignment: .leading, spacing: 12) {
                HStack {
                    Text(mapping.cleanIsoformId)
                        .font(.system(.headline, design: .monospaced))
                        .foregroundStyle(.white)

                    if mapping.isCanonical {
                        badge("CANONICAL", color: .g2pSuccess)
                    }
                    if mapping.isMANETranscript {
                        badge("MANE", color: .g2pWarning)
                    }
                    if mapping.isCanonicalTranscript {
                        badge("(*)", color: .g2pAccent)
                    }
                    Spacer()
                }

                LazyVGrid(columns: [GridItem(.flexible()), GridItem(.flexible())], spacing: 8) {
                    infoCell("Ensembl Gene", mapping.ensemblGeneId)
                    infoCell("Ensembl Protein", mapping.ensemblProteinId)
                    infoCell("Ensembl Transcript",
                             mapping.ensemblTranscriptId.replacingOccurrences(of: "(*)", with: ""))
                    infoCell("RefSeq mRNA",
                             mapping.refseqMRNAId.replacingOccurrences(of: "(MANE)", with: ""))
                }

                if !mapping.pdbIds.isEmpty {
                    VStack(alignment: .leading, spacing: 6) {
                        Text("PDB Structures (\(mapping.pdbIds.count))")
                            .font(.caption)
                            .foregroundStyle(Color.g2pTextMuted)

                        FlowLayout(spacing: 6) {
                            ForEach(mapping.pdbIds, id: \.self) { pdbId in
                                Button {
                                    if let url = URL(string: "https://www.rcsb.org/structure/\(pdbId)") {
                                        UIApplication.shared.open(url)
                                    }
                                } label: {
                                    Text(pdbId)
                                        .font(.system(.caption2, design: .monospaced, weight: .medium))
                                        .foregroundStyle(Color.g2pAccent)
                                        .padding(.horizontal, 8)
                                        .padding(.vertical, 4)
                                        .background(Color.g2pAccent.opacity(0.15))
                                        .clipShape(RoundedRectangle(cornerRadius: 6))
                                }
                            }
                        }
                    }
                } else {
                    Text("No PDB structures available")
                        .font(.caption)
                        .foregroundStyle(Color.g2pTextMuted.opacity(0.5))
                }
            }
            .padding(16)
        }
        .background(Color.g2pCard)
        .clipShape(RoundedRectangle(cornerRadius: 12))
    }

    // MARK: - Alignment Section

    @ViewBuilder
    private var alignmentSection: some View {
        let alternatives = viewModel.isoformMappings.filter { !$0.isCanonical }
        let canonical = viewModel.isoformMappings.first { $0.isCanonical }

        if alternatives.count > 0, let canon = canonical {
            VStack(alignment: .leading, spacing: 12) {
                Text("Isoform Alignment")
                    .font(.headline)
                    .foregroundStyle(.white)

                HStack {
                    Text("Compare \(canon.cleanIsoformId) vs")
                        .font(.subheadline)
                        .foregroundStyle(Color.g2pTextMuted)

                    Picker("Alternative", selection: $selectedAlternative) {
                        Text("Select...").tag(nil as String?)
                        ForEach(alternatives) { alt in
                            Text(alt.cleanIsoformId).tag(alt.cleanIsoformId as String?)
                        }
                    }
                    .tint(.g2pAccent)
                    .onChange(of: selectedAlternative) { _, newValue in
                        if let alt = newValue {
                            Task {
                                await viewModel.loadAlignment(
                                    canonical: canon.cleanIsoformId,
                                    alternative: alt
                                )
                            }
                        }
                    }
                }

                if let alignment = viewModel.alignment {
                    alignmentViewer(alignment)
                }
            }
        }
    }

    private func alignmentViewer(_ alignment: IsoformAlignment) -> some View {
        VStack(alignment: .leading, spacing: 8) {
            HStack {
                Text("\(alignment.gapCount) gaps detected")
                    .font(.system(.caption, design: .monospaced))
                    .foregroundStyle(Color.g2pDanger)
                Spacer()
                Text("\(alignment.positions.count) positions")
                    .font(.caption)
                    .foregroundStyle(Color.g2pTextMuted)
            }

            ScrollView(.horizontal) {
                VStack(spacing: 4) {
                    // Canonical track
                    HStack(spacing: 0) {
                        Text(alignment.canonicalId)
                            .font(.system(.caption2, design: .monospaced))
                            .foregroundStyle(Color.g2pSuccess)
                            .frame(width: 80, alignment: .trailing)
                            .padding(.trailing, 4)

                        Canvas { context, size in
                            let bw = max(size.width / CGFloat(alignment.positions.count), 1)
                            for (idx, _) in alignment.positions.enumerated() {
                                let x = CGFloat(idx) * bw
                                let rect = CGRect(x: x, y: 2, width: max(bw - 0.3, 0.5), height: size.height - 4)
                                context.fill(Path(rect), with: .color(.g2pSuccess.opacity(0.6)))
                            }
                        }
                        .frame(width: max(CGFloat(alignment.positions.count) * 2, 300), height: 20)
                    }

                    // Alternative track
                    HStack(spacing: 0) {
                        Text(alignment.alternativeId)
                            .font(.system(.caption2, design: .monospaced))
                            .foregroundStyle(Color.g2pAccent)
                            .frame(width: 80, alignment: .trailing)
                            .padding(.trailing, 4)

                        Canvas { context, size in
                            let bw = max(size.width / CGFloat(alignment.positions.count), 1)
                            for (idx, pos) in alignment.positions.enumerated() {
                                let x = CGFloat(idx) * bw
                                let rect = CGRect(x: x, y: 2, width: max(bw - 0.3, 0.5), height: size.height - 4)
                                let color: Color = pos.isGap ? .g2pDanger : .g2pAccent.opacity(0.6)
                                if pos.isGap {
                                    context.stroke(
                                        Path(rect),
                                        with: .color(color),
                                        style: StrokeStyle(lineWidth: 0.5, dash: [2, 2])
                                    )
                                } else {
                                    context.fill(Path(rect), with: .color(color))
                                }
                            }
                        }
                        .frame(width: max(CGFloat(alignment.positions.count) * 2, 300), height: 20)
                    }
                }
            }
            .padding(12)
            .background(Color.g2pElevated)
            .clipShape(RoundedRectangle(cornerRadius: 8))

            if !alignment.gapRanges.isEmpty {
                VStack(alignment: .leading, spacing: 4) {
                    Text("Gap Regions:")
                        .font(.caption)
                        .foregroundStyle(Color.g2pTextMuted)
                    ForEach(alignment.gapRanges.prefix(5), id: \.lowerBound) { range in
                        Text("Residues \(range.lowerBound)-\(range.upperBound) (\(range.count) aa)")
                            .font(.system(.caption2, design: .monospaced))
                            .foregroundStyle(Color.g2pDanger.opacity(0.8))
                    }
                    if alignment.gapRanges.count > 5 {
                        Text("... and \(alignment.gapRanges.count - 5) more")
                            .font(.caption2)
                            .foregroundStyle(Color.g2pTextMuted)
                    }
                }
            }
        }
        .padding(12)
        .background(Color.g2pCard)
        .clipShape(RoundedRectangle(cornerRadius: 12))
    }

    // MARK: - Helpers

    private func badge(_ text: String, color: Color) -> some View {
        Text(text)
            .font(.system(.caption2, weight: .bold))
            .foregroundStyle(color)
            .padding(.horizontal, 6)
            .padding(.vertical, 2)
            .background(color.opacity(0.15))
            .clipShape(RoundedRectangle(cornerRadius: 4))
    }

    private func infoCell(_ label: String, _ value: String) -> some View {
        VStack(alignment: .leading, spacing: 2) {
            Text(label)
                .font(.caption2)
                .foregroundStyle(Color.g2pTextMuted)
            Text(value.isEmpty ? "-" : value)
                .font(.system(.caption, design: .monospaced))
                .foregroundStyle(.white)
                .lineLimit(1)
        }
    }
}

// MARK: - FlowLayout

struct FlowLayout: Layout {
    var spacing: CGFloat = 8

    func sizeThatFits(proposal: ProposedViewSize, subviews: Subviews, cache: inout ()) -> CGSize {
        let result = arrange(proposal: proposal, subviews: subviews)
        return result.size
    }

    func placeSubviews(in bounds: CGRect, proposal: ProposedViewSize, subviews: Subviews, cache: inout ()) {
        let result = arrange(proposal: proposal, subviews: subviews)
        for (index, subview) in subviews.enumerated() {
            if index < result.positions.count {
                subview.place(at: CGPoint(
                    x: bounds.minX + result.positions[index].x,
                    y: bounds.minY + result.positions[index].y
                ), proposal: .unspecified)
            }
        }
    }

    private func arrange(proposal: ProposedViewSize, subviews: Subviews) -> (positions: [CGPoint], size: CGSize) {
        let maxWidth = proposal.width ?? .infinity
        var positions: [CGPoint] = []
        var x: CGFloat = 0
        var y: CGFloat = 0
        var rowHeight: CGFloat = 0
        var maxX: CGFloat = 0

        for subview in subviews {
            let size = subview.sizeThatFits(.unspecified)
            if x + size.width > maxWidth, x > 0 {
                x = 0
                y += rowHeight + spacing
                rowHeight = 0
            }
            positions.append(CGPoint(x: x, y: y))
            rowHeight = max(rowHeight, size.height)
            x += size.width + spacing
            maxX = max(maxX, x)
        }

        return (positions, CGSize(width: maxX, height: y + rowHeight))
    }
}
