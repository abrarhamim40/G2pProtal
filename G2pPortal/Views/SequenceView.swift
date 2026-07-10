//
//  G2pPortalApp.swift
//  G2pPortal
//
//  Created by Abrar Hamim on 22/4/26.
//
import SwiftUI

enum SequenceTrack: String, CaseIterable, Identifiable {
    case gnomAD, clinVar, pLDDT, asa, ss, aa, domain, region, motif, disulfide, functional

    var id: String { rawValue }

    var label: String {
        switch self {
        case .gnomAD: return "gnomAD"
        case .clinVar: return "ClinVar"
        case .pLDDT: return "pLDDT"
        case .asa: return "Surface Area"
        case .ss: return "Secondary Str"
        case .aa: return "AA Properties"
        case .domain: return "Domains"
        case .region: return "Region"
        case .motif: return "Motif"
        case .disulfide: return "Disulfide"
        case .functional: return "Functional"
        }
    }

    var group: String {
        switch self {
        case .gnomAD, .clinVar: return "Variants"
        case .pLDDT, .asa, .ss: return "Structural"
        case .aa: return "Physicochemical"
        case .domain, .region, .motif, .disulfide: return "UniProt Annotations"
        case .functional: return "Functional Sites"
        }
    }
}

struct SequenceView: View {
    @Bindable var viewModel: ProteinViewModel
    @State private var zoomScale: CGFloat = 1.0
    @State private var baseZoom: CGFloat = 1.0
    @State private var visibleTracks: Set<SequenceTrack> = Set(SequenceTrack.allCases)
    @State private var showFilterSheet = false

    private let barWidth: CGFloat = 3
    private let trackHeight: CGFloat = 48
    private let trackGap: CGFloat = 10
    private let labelWidth: CGFloat = 100

    var body: some View {
        NavigationStack {
            if viewModel.features.isEmpty {
                EmptyStateView(icon: "chart.bar.xaxis", title: "No Sequence Data",
                               message: "Load a protein from the Search tab to view sequence features")
            } else {
                sequenceContent
            }
        }
        .sheet(isPresented: $viewModel.showResidueDetail) {
            if let residue = viewModel.selectedResidue {
                ResidueDetailSheet(feature: residue)
                    .presentationDetents([.medium, .large])
            }
        }
        .sheet(isPresented: $showFilterSheet) {
            TrackFilterSheet(visibleTracks: $visibleTracks)
                .presentationDetents([.medium])
        }
    }

    private var totalWidth: CGFloat {
        barWidth * CGFloat(viewModel.features.count) * zoomScale
    }

    private var effectiveBarWidth: CGFloat {
        barWidth * zoomScale
    }

    /// Maps a 1-based protein residueId to its 0-based column index in `features`.
    /// residueId-keyed data (variants, disulfide bonds) is positioned through this
    /// so it stays aligned with the index-based structural tracks even when the
    /// residues are not contiguous from 1.
    private var residueIndexMap: [Int: Int] {
        Dictionary(
            viewModel.features.enumerated().map { ($1.residueId, $0) },
            uniquingKeysWith: { first, _ in first }
        )
    }

    private var sequenceContent: some View {
        VStack(spacing: 0) {
            infoBar

            ScrollView(.vertical) {
                HStack(alignment: .top, spacing: 0) {
                    labelsColumn
                    ScrollView(.horizontal) {
                        tracksColumn
                    }
                }
            }
            .background(Color.g2pBg)
            .simultaneousGesture(
                MagnificationGesture()
                    .onChanged { value in
                        zoomScale = min(max(baseZoom * value, 0.5), 8)
                    }
                    .onEnded { _ in
                        baseZoom = zoomScale
                    }
            )
        }
        .navigationTitle("\(viewModel.geneName) Sequence")
        .navigationBarTitleDisplayMode(.inline)
    }

    private var infoBar: some View {
        HStack(spacing: 12) {
            Text("\(viewModel.features.count) res")
                .font(.system(.caption, design: .monospaced))
                .foregroundStyle(Color.g2pTextMuted)
            Spacer()
            Text("\(zoomScale, specifier: "%.1f")x")
                .font(.system(.caption, design: .monospaced))
                .foregroundStyle(Color.g2pAccent)
            HStack(spacing: 10) {
                Button { withAnimation { zoomScale = max(zoomScale / 1.5, 0.5); baseZoom = zoomScale } } label: {
                    Image(systemName: "minus.magnifyingglass").foregroundStyle(Color.g2pTextMuted)
                }
                Button { withAnimation { zoomScale = min(zoomScale * 1.5, 8); baseZoom = zoomScale } } label: {
                    Image(systemName: "plus.magnifyingglass").foregroundStyle(Color.g2pTextMuted)
                }
            }
            Button { showFilterSheet = true } label: {
                HStack(spacing: 4) {
                    Image(systemName: "line.3.horizontal.decrease.circle")
                    Text("\(visibleTracks.count)/\(SequenceTrack.allCases.count)")
                        .font(.system(.caption2, design: .monospaced))
                }
                .foregroundStyle(visibleTracks.count == SequenceTrack.allCases.count ? Color.g2pTextMuted : Color.g2pAccent)
            }
        }
        .padding(.horizontal, 16)
        .padding(.vertical, 8)
        .background(Color.g2pCard)
    }

    private var labelsColumn: some View {
        VStack(spacing: trackGap) {
            ForEach(SequenceTrack.allCases) { track in
                if visibleTracks.contains(track) {
                    trackLabel(track.label, height: heightFor(track))
                }
            }
        }
        .padding(.top, 4)
    }

    private func heightFor(_ track: SequenceTrack) -> CGFloat {
        switch track {
        case .region: return regionTrackHeight
        case .functional: return functionalTrackHeight
        default: return trackHeight
        }
    }

    private func trackLabel(_ text: String, height: CGFloat) -> some View {
        Text(text)
            .font(.system(.caption2, design: .monospaced))
            .foregroundStyle(Color.g2pTextMuted)
            .frame(width: labelWidth, height: height, alignment: .trailing)
            .padding(.trailing, 4)
    }

    // Region can have multiple overlapping lanes
    private var regionTrackHeight: CGFloat {
        let lanes = computeRegionLanes().count
        return max(CGFloat(lanes) * 24 + 4, trackHeight)
    }

    // Functional has 4 sub-lanes
    private var functionalTrackHeight: CGFloat { 56 }

    private var tracksColumn: some View {
        VStack(spacing: trackGap) {
            if visibleTracks.contains(.gnomAD) { gnomADTrack }
            if visibleTracks.contains(.clinVar) { clinVarTrack }
            if visibleTracks.contains(.pLDDT) { pLDDTTrack }
            if visibleTracks.contains(.asa) { asaTrack }
            if visibleTracks.contains(.ss) { ssTrack }
            if visibleTracks.contains(.aa) { aaPropertiesTrack }
            if visibleTracks.contains(.domain) { domainTrack }
            if visibleTracks.contains(.region) { regionTrack }
            if visibleTracks.contains(.motif) { motifTrack }
            if visibleTracks.contains(.disulfide) { disulfideTrack }
            if visibleTracks.contains(.functional) { functionalTrack }
        }
        .padding(.top, 4)
    }

    // MARK: - Variant tracks

    private var gnomADTrack: some View {
        Canvas { context, size in
            let bw = effectiveBarWidth
            let indexByResidueId = residueIndexMap
            // Group variants by position to show stacked dots
            let byPos = Dictionary(grouping: viewModel.gnomadVariants, by: \.proteinPosition)
            let maxStack: CGFloat = 4

            for (pos, variants) in byPos {
                guard let idx = indexByResidueId[pos] else { continue }
                let x = CGFloat(idx) * bw + bw / 2
                let stack = min(CGFloat(variants.count), maxStack)
                for i in 0..<Int(stack) {
                    let y = size.height - 6 - CGFloat(i) * 6
                    let v = variants[min(i, variants.count - 1)]
                    let color = gnomadDotColor(v.type)
                    let rect = CGRect(x: x - 2.5, y: y - 2.5, width: 5, height: 5)
                    context.fill(Path(ellipseIn: rect), with: .color(color))
                }
                if variants.count > Int(maxStack) {
                    context.draw(
                        Text("+\(variants.count - Int(maxStack))").font(.system(size: 6)).foregroundStyle(.white),
                        at: CGPoint(x: x, y: size.height - 6 - maxStack * 6 - 4),
                        anchor: .center
                    )
                }
            }
        }
        .frame(width: totalWidth, height: trackHeight)
        .contentShape(Rectangle())
        .onTapGesture { location in handleVariantTap(at: location, source: .gnomAD) }
    }

    private var clinVarTrack: some View {
        Canvas { context, size in
            let bw = effectiveBarWidth
            let indexByResidueId = residueIndexMap
            let byPos = Dictionary(grouping: viewModel.clinvarVariants, by: \.proteinPosition)
            let maxStack: CGFloat = 4

            for (pos, variants) in byPos {
                guard let idx = indexByResidueId[pos] else { continue }
                let x = CGFloat(idx) * bw + bw / 2
                let stack = min(CGFloat(variants.count), maxStack)
                for i in 0..<Int(stack) {
                    let y = size.height - 6 - CGFloat(i) * 6
                    let v = variants[min(i, variants.count - 1)]
                    let color = clinvarDotColor(v.clinicalSignificance)
                    let rect = CGRect(x: x - 2.5, y: y - 2.5, width: 5, height: 5)
                    context.fill(Path(ellipseIn: rect), with: .color(color))
                }
                if variants.count > Int(maxStack) {
                    context.draw(
                        Text("+\(variants.count - Int(maxStack))").font(.system(size: 6)).foregroundStyle(.white),
                        at: CGPoint(x: x, y: size.height - 6 - maxStack * 6 - 4),
                        anchor: .center
                    )
                }
            }
        }
        .frame(width: totalWidth, height: trackHeight)
        .contentShape(Rectangle())
        .onTapGesture { location in handleVariantTap(at: location, source: .clinVar) }
    }

    private func gnomadDotColor(_ type: VariantType) -> Color {
        switch type {
        case .missense: return Color(red: 0.4, green: 0.6, blue: 0.95)
        case .nonsense: return .g2pDanger
        case .frameshift: return .g2pPurple
        case .synonymous: return .g2pTextMuted.opacity(0.6)
        case .inFrameIndel: return .g2pCyan
        default: return .g2pTextMuted
        }
    }

    private func clinvarDotColor(_ cs: ClinicalSignificance?) -> Color {
        switch cs {
        case .pathogenicLikely: return .g2pDanger
        case .benignLikely: return .g2pSuccess
        case .uncertain: return .g2pWarning
        case .conflicting: return .g2pPurple
        default: return Color(red: 0.96, green: 0.62, blue: 0.043)
        }
    }

    private func handleVariantTap(at location: CGPoint, source: VariantSource) {
        let index = Int(location.x / effectiveBarWidth)
        guard index >= 0, index < viewModel.features.count else { return }
        let feature = viewModel.features[index]
        let residueId = feature.residueId
        let variants: [Variant]
        switch source {
        case .gnomAD: variants = viewModel.gnomadVariants.filter { $0.proteinPosition == residueId }
        case .clinVar: variants = viewModel.clinvarVariants.filter { $0.proteinPosition == residueId }
        }
        guard !variants.isEmpty else { return }
        UIImpactFeedbackGenerator(style: .light).impactOccurred()
        viewModel.selectedResidue = feature
        viewModel.showResidueDetail = true
        viewModel.highlightedResidues = [residueId]
    }

    // MARK: - Track 1: pLDDT

    private var pLDDTTrack: some View {
        Canvas { context, size in
            let features = viewModel.features
            let bw = effectiveBarWidth

            // Reference lines
            for threshold: Double in [50, 70, 90] {
                let y = size.height - (CGFloat(threshold) / 100.0 * (size.height - 4))
                var dashPath = Path()
                dashPath.move(to: CGPoint(x: 0, y: y))
                dashPath.addLine(to: CGPoint(x: size.width, y: y))
                context.stroke(dashPath, with: .color(.white.opacity(0.15)), style: StrokeStyle(lineWidth: 0.5, dash: [4, 4]))
            }

            for (idx, f) in features.enumerated() {
                guard let val = f.pLDDT else { continue }
                let h = CGFloat(val) / 100.0 * (size.height - 4)
                let x = CGFloat(idx) * bw
                let rect = CGRect(x: x, y: size.height - h, width: max(bw - 0.5, 0.5), height: h)
                let color = Color.pLDDTColor(val)
                context.fill(Path(rect), with: .color(color))

                if viewModel.highlightedResidues.contains(f.residueId) {
                    context.fill(Path(CGRect(x: x, y: 0, width: bw, height: size.height)), with: .color(.white.opacity(0.3)))
                }
            }
        }
        .frame(width: totalWidth, height: trackHeight)
        .contentShape(Rectangle())
        .onTapGesture { location in
            handleTap(at: location)
        }
    }

    // MARK: - Track 2: Surface Area

    private var asaTrack: some View {
        Canvas { context, size in
            let features = viewModel.features
            let bw = effectiveBarWidth
            let maxASA = viewModel.maxASA

            for (idx, f) in features.enumerated() {
                guard let val = f.accessibleSurfaceArea else { continue }
                let h = CGFloat(val / maxASA) * (size.height - 4)
                let x = CGFloat(idx) * bw
                let rect = CGRect(x: x, y: size.height - h, width: max(bw - 0.5, 0.5), height: h)
                context.fill(Path(rect), with: .color(.g2pWarning.opacity(0.8)))
            }
        }
        .frame(width: totalWidth, height: trackHeight)
        .contentShape(Rectangle())
        .onTapGesture { location in handleTap(at: location) }
    }

    // MARK: - Track 3: Secondary Structure

    private var ssTrack: some View {
        Canvas { context, size in
            let features = viewModel.features
            let bw = effectiveBarWidth

            for (idx, f) in features.enumerated() {
                let x = CGFloat(idx) * bw
                let color = Color.ssColor(f.ssLetter)
                let rect = CGRect(x: x, y: 4, width: max(bw - 0.5, 0.5), height: size.height - 8)
                context.fill(Path(rect), with: .color(color))
            }
        }
        .frame(width: totalWidth, height: trackHeight)
        .contentShape(Rectangle())
        .onTapGesture { location in handleTap(at: location) }
    }

    // MARK: - Track 4: Amino Acid Properties

    private var aaPropertiesTrack: some View {
        Canvas { context, size in
            let features = viewModel.features
            let bw = effectiveBarWidth

            for (idx, f) in features.enumerated() {
                let x = CGFloat(idx) * bw
                let color = aaPropertyColor(f.aaPropertyCategory)
                let rect = CGRect(x: x, y: 4, width: max(bw - 0.5, 0.5), height: size.height - 8)
                context.fill(Path(rect), with: .color(color))
            }
        }
        .frame(width: totalWidth, height: trackHeight)
        .contentShape(Rectangle())
        .onTapGesture { location in handleTap(at: location) }
    }

    private func aaPropertyColor(_ category: String?) -> Color {
        switch category {
        case "aliphatic": return .g2pSuccess.opacity(0.7)
        case "aromatic": return .g2pPurple.opacity(0.7)
        case "positive": return .g2pAccent.opacity(0.7)
        case "negative": return .g2pDanger.opacity(0.7)
        case "polar": return .g2pCyan.opacity(0.7)
        case "sulfur": return .g2pWarning.opacity(0.7)
        case "special": return .g2pPink.opacity(0.7)
        default: return .g2pTextMuted.opacity(0.2)
        }
    }

    // MARK: - Track 5: Domains (base name only, no trailing number)

    private var domainTrack: some View {
        Canvas { context, size in
            let segments = computeDomainSegments()
            let bw = effectiveBarWidth

            for segment in segments {
                let x = CGFloat(segment.startIndex) * bw
                let w = CGFloat(segment.endIndex - segment.startIndex + 1) * bw
                let color = Color.domainColor(segment.source)
                let cleanLabel = cleanDomainLabel(segment.label)

                let rect = CGRect(x: x, y: 4, width: w, height: size.height - 8)
                let rrect = Path(roundedRect: rect, cornerRadius: 4)
                context.fill(rrect, with: .color(color.opacity(0.6)))
                context.stroke(rrect, with: .color(color), lineWidth: 1)

                if w > 40 {
                    context.draw(
                        Text(cleanLabel).font(.system(size: 7, weight: .medium)).foregroundStyle(.white),
                        at: CGPoint(x: x + w / 2, y: size.height / 2),
                        anchor: .center
                    )
                }
            }
        }
        .frame(width: totalWidth, height: trackHeight)
        .contentShape(Rectangle())
        .onTapGesture { location in
            handleSegmentTap(at: location, segments: computeDomainSegments())
        }
    }

    /// "LDL-receptor class A 1" → "LDL-receptor class A"
    /// "EGF-like 2; calcium-binding" → "EGF-like"
    private func cleanDomainLabel(_ label: String) -> String {
        var cleaned = label
        // Remove "; anything" suffix
        if let semi = cleaned.firstIndex(of: ";") {
            cleaned = String(cleaned[..<semi])
        }
        cleaned = cleaned.trimmingCharacters(in: .whitespaces)
        // Remove trailing number
        if let lastSpace = cleaned.lastIndex(of: " ") {
            let suffix = String(cleaned[cleaned.index(after: lastSpace)...])
            if Int(suffix) != nil {
                cleaned = String(cleaned[..<lastSpace])
            }
        }
        return cleaned.trimmingCharacters(in: .whitespaces)
    }

    // MARK: - Track 6: Region (separate, multi-lane)

    private var regionTrack: some View {
        // Compute lanes once and derive the height from them, instead of calling
        // regionTrackHeight (which would scan the features again).
        let lanes = computeRegionLanes()
        let height = max(CGFloat(lanes.count) * 24 + 4, trackHeight)

        return Canvas { context, size in
            let bw = effectiveBarWidth
            let laneH: CGFloat = 22
            let gap: CGFloat = 2

            for (laneIdx, segs) in lanes.enumerated() {
                let yOff = CGFloat(laneIdx) * (laneH + gap) + 2
                for seg in segs {
                    let x = CGFloat(seg.startIndex) * bw
                    let w = CGFloat(seg.endIndex - seg.startIndex + 1) * bw
                    let rect = CGRect(x: x, y: yOff, width: w, height: laneH)
                    let rrect = Path(roundedRect: rect, cornerRadius: 4)
                    context.fill(rrect, with: .color(.g2pCyan.opacity(0.45)))
                    context.stroke(rrect, with: .color(.g2pCyan), lineWidth: 0.8)
                    if w > 40 {
                        context.draw(
                            Text(seg.label).font(.system(size: 7)).foregroundStyle(.white),
                            at: CGPoint(x: x + w / 2, y: yOff + laneH / 2), anchor: .center
                        )
                    }
                }
            }
        }
        .frame(width: totalWidth, height: height)
        .contentShape(Rectangle())
        .onTapGesture { location in
            handleSegmentTap(at: location, segments: computeAnnotationSegments(keyPath: \.region))
        }
    }

    /// Pack region segments into lanes so overlapping ones stack vertically
    private func computeRegionLanes() -> [[DomainSegment]] {
        let segs = computeAnnotationSegments(keyPath: \.region)
        guard !segs.isEmpty else { return [segs] }

        var lanes: [[DomainSegment]] = []
        for seg in segs {
            var placed = false
            for i in lanes.indices {
                if let last = lanes[i].last, last.endIndex < seg.startIndex {
                    lanes[i].append(seg)
                    placed = true
                    break
                }
            }
            if !placed {
                lanes.append([seg])
            }
        }
        return lanes.isEmpty ? [[]] : lanes
    }

    // MARK: - Track 7: Motif (separate)

    private var motifTrack: some View {
        Canvas { context, size in
            let bw = effectiveBarWidth
            let segs = computeAnnotationSegments(keyPath: \.motif)

            for seg in segs {
                let x = CGFloat(seg.startIndex) * bw
                let w = CGFloat(seg.endIndex - seg.startIndex + 1) * bw
                let rect = CGRect(x: x, y: 4, width: w, height: size.height - 8)
                let rrect = Path(roundedRect: rect, cornerRadius: 4)
                context.fill(rrect, with: .color(.g2pWarning.opacity(0.45)))
                context.stroke(rrect, with: .color(.g2pWarning), lineWidth: 0.8)
                if w > 40 {
                    context.draw(
                        Text(seg.label).font(.system(size: 7)).foregroundStyle(.white),
                        at: CGPoint(x: x + w / 2, y: size.height / 2), anchor: .center
                    )
                }
            }
        }
        .frame(width: totalWidth, height: trackHeight)
        .contentShape(Rectangle())
        .onTapGesture { location in
            handleSegmentTap(at: location, segments: computeAnnotationSegments(keyPath: \.motif))
        }
    }

    // MARK: - Track 7: Disulfide Bonds

    private var disulfideTrack: some View {
        Canvas { context, size in
            let features = viewModel.features
            let bw = effectiveBarWidth
            let pairs = viewModel.disulfidePairs
            let indexByResidueId = residueIndexMap

            // Markers — positioned by array index, consistent with the other tracks.
            for (idx, f) in features.enumerated() where f.disulfideBond != nil {
                let x = CGFloat(idx) * bw + bw / 2
                let rect = CGRect(x: x - 2, y: size.height - 8, width: 4, height: 4)
                context.fill(Path(ellipseIn: rect), with: .color(.g2pOrange))
            }

            // Arcs — convert residueId endpoints to array indices before drawing.
            for (a, b) in pairs {
                guard let ai = indexByResidueId[a], let bi = indexByResidueId[b] else { continue }
                let fromX = CGFloat(ai) * bw + bw / 2
                let toX = CGFloat(bi) * bw + bw / 2
                let midX = (fromX + toX) / 2
                let arcH = min(abs(toX - fromX) * 0.25, size.height - 10)

                var arc = Path()
                arc.move(to: CGPoint(x: fromX, y: size.height - 6))
                arc.addQuadCurve(
                    to: CGPoint(x: toX, y: size.height - 6),
                    control: CGPoint(x: midX, y: size.height - 6 - arcH)
                )
                context.stroke(arc, with: .color(.g2pOrange.opacity(0.7)), lineWidth: 1)
            }
        }
        .frame(width: totalWidth, height: trackHeight)
    }

    // MARK: - Track 9: Functional Sites (ranged blocks, web-style)

    private var functionalTrack: some View {
        Canvas { context, size in
            let bw = effectiveBarWidth
            let laneH: CGFloat = 12
            let gap: CGFloat = 2

            // 4 sub-lanes: active site, binding site, PTM, mutagenesis
            let lanes: [(KeyPath<ProteinFeature, String?>, Color, String)] = [
                (\.activeSite, .g2pDanger, "Active site"),
                (\.bindingSite, .g2pPurple, "Binding site"),
            ]
            let ptmLane: (check: (ProteinFeature) -> Bool, color: Color, label: String) =
                ({ $0.hasPTM }, .g2pSuccess, "PTM")
            let mutaLane: (KeyPath<ProteinFeature, String?>, Color, String) =
                (\.mutagenesis, .g2pWarning, "Mutagenesis")

            // Active site & binding site
            for (laneIdx, lane) in lanes.enumerated() {
                let yOff = CGFloat(laneIdx) * (laneH + gap)
                let segs = computeAnnotationSegments(keyPath: lane.0)
                for seg in segs {
                    let x = CGFloat(seg.startIndex) * bw
                    let w = CGFloat(seg.endIndex - seg.startIndex + 1) * bw
                    let rect = CGRect(x: x, y: yOff, width: w, height: laneH)
                    let rrect = Path(roundedRect: rect, cornerRadius: 3)
                    context.fill(rrect, with: .color(lane.1.opacity(0.6)))
                    context.stroke(rrect, with: .color(lane.1), lineWidth: 0.8)
                    if w > 50 {
                        context.draw(Text(lane.2).font(.system(size: 6)).foregroundStyle(.white),
                                     at: CGPoint(x: x + w / 2, y: yOff + laneH / 2), anchor: .center)
                    }
                }
            }

            // PTM lane (uses hasPTM bool, not a single keypath)
            let ptmYOff = CGFloat(2) * (laneH + gap)
            let ptmSegs = computeBoolSegments { $0.hasPTM }
            for seg in ptmSegs {
                let x = CGFloat(seg.startIndex) * bw
                let w = CGFloat(seg.endIndex - seg.startIndex + 1) * bw
                let rect = CGRect(x: x, y: ptmYOff, width: w, height: laneH)
                let rrect = Path(roundedRect: rect, cornerRadius: 3)
                context.fill(rrect, with: .color(ptmLane.color.opacity(0.6)))
                context.stroke(rrect, with: .color(ptmLane.color), lineWidth: 0.8)
                if w > 50 {
                    context.draw(Text(ptmLane.label).font(.system(size: 6)).foregroundStyle(.white),
                                 at: CGPoint(x: x + w / 2, y: ptmYOff + laneH / 2), anchor: .center)
                }
            }

            // Mutagenesis lane
            let mutaYOff = CGFloat(3) * (laneH + gap)
            let mutaSegs = computeAnnotationSegments(keyPath: mutaLane.0)
            for seg in mutaSegs {
                let x = CGFloat(seg.startIndex) * bw
                let w = CGFloat(seg.endIndex - seg.startIndex + 1) * bw
                let rect = CGRect(x: x, y: mutaYOff, width: w, height: laneH)
                let rrect = Path(roundedRect: rect, cornerRadius: 3)
                context.fill(rrect, with: .color(mutaLane.1.opacity(0.6)))
                context.stroke(rrect, with: .color(mutaLane.1), lineWidth: 0.8)
                if w > 50 {
                    context.draw(Text(mutaLane.2).font(.system(size: 6)).foregroundStyle(.white),
                                 at: CGPoint(x: x + w / 2, y: mutaYOff + laneH / 2), anchor: .center)
                }
            }
        }
        .frame(width: totalWidth, height: functionalTrackHeight)
        .contentShape(Rectangle())
        .onTapGesture { location in handleTap(at: location) }
    }

    // MARK: - Helpers

    /// Tap on domain/region/motif box → always show the 1st residue of that box
    private func handleSegmentTap(at location: CGPoint, segments: [DomainSegment]) {
        let index = Int(location.x / effectiveBarWidth)
        guard index >= 0, index < viewModel.features.count else { return }
        // Find which segment this tap falls in
        if let seg = segments.first(where: { index >= $0.startIndex && index <= $0.endIndex }) {
            UIImpactFeedbackGenerator(style: .light).impactOccurred()
            let feature = viewModel.features[seg.startIndex]
            viewModel.selectedResidue = feature
            viewModel.showResidueDetail = true
            viewModel.highlightedResidues = [feature.residueId]
        }
    }

    private func handleTap(at location: CGPoint) {
        let index = Int(location.x / effectiveBarWidth)
        if index >= 0, index < viewModel.features.count {
            UIImpactFeedbackGenerator(style: .light).impactOccurred()
            let feature = viewModel.features[index]
            viewModel.selectedResidue = feature
            viewModel.showResidueDetail = true
            viewModel.highlightedResidues = [feature.residueId]
        }
    }

    private struct DomainSegment {
        let startIndex: Int
        let endIndex: Int
        let label: String
        let source: String
    }

    /// Group consecutive residues where a bool check is true into segments
    private func computeBoolSegments(check: (ProteinFeature) -> Bool) -> [DomainSegment] {
        var segments: [DomainSegment] = []
        var start: Int?

        for (idx, f) in viewModel.features.enumerated() {
            if check(f) {
                if start == nil { start = idx }
            } else {
                if let s = start {
                    segments.append(DomainSegment(startIndex: s, endIndex: idx - 1, label: "", source: ""))
                    start = nil
                }
            }
        }
        if let s = start {
            segments.append(DomainSegment(startIndex: s, endIndex: viewModel.features.count - 1, label: "", source: ""))
        }
        return segments
    }

    /// Group consecutive residues that have ANY value for the keyPath into one box.
    /// Label = 1st residue's text only.
    private func computeAnnotationSegments(keyPath: KeyPath<ProteinFeature, String?>) -> [DomainSegment] {
        var segments: [DomainSegment] = []
        var start: Int?
        var firstLabel: String?

        for (idx, f) in viewModel.features.enumerated() {
            if f[keyPath: keyPath] != nil {
                if start == nil {
                    start = idx
                    firstLabel = f[keyPath: keyPath]
                }
            } else {
                if let s = start, let label = firstLabel {
                    segments.append(DomainSegment(startIndex: s, endIndex: idx - 1, label: label, source: ""))
                }
                start = nil
                firstLabel = nil
            }
        }
        if let s = start, let label = firstLabel {
            segments.append(DomainSegment(startIndex: s, endIndex: viewModel.features.count - 1, label: label, source: ""))
        }
        return segments
    }

    /// Group consecutive domain-annotated residues into one box.
    /// Label & source from 1st residue only.
    private func computeDomainSegments() -> [DomainSegment] {
        var segments: [DomainSegment] = []
        var start: Int?
        var firstLabel: String?
        var firstSource: String?

        for (idx, f) in viewModel.features.enumerated() {
            if let ann = f.domainAnnotation, let src = f.domainSource {
                if start == nil {
                    start = idx
                    firstLabel = ann
                    firstSource = src
                }
            } else {
                if let s = start, let label = firstLabel, let source = firstSource {
                    segments.append(DomainSegment(startIndex: s, endIndex: idx - 1, label: label, source: source))
                }
                start = nil
                firstLabel = nil
                firstSource = nil
            }
        }
        if let s = start, let label = firstLabel, let source = firstSource {
            segments.append(DomainSegment(startIndex: s, endIndex: viewModel.features.count - 1, label: label, source: source))
        }
        return segments
    }
}

// MARK: - Track Filter Sheet

private struct TrackFilterSheet: View {
    @Binding var visibleTracks: Set<SequenceTrack>
    @Environment(\.dismiss) private var dismiss

    private var grouped: [(group: String, tracks: [SequenceTrack])] {
        let groupOrder = ["Variants", "Structural", "Physicochemical", "UniProt Annotations", "Functional Sites"]
        let dict = Dictionary(grouping: SequenceTrack.allCases, by: \.group)
        return groupOrder.compactMap { key in
            guard let tracks = dict[key] else { return nil }
            return (key, tracks)
        }
    }

    var body: some View {
        NavigationStack {
            List {
                ForEach(grouped, id: \.group) { section in
                    Section(section.group) {
                        ForEach(section.tracks) { track in
                            Toggle(track.label, isOn: Binding(
                                get: { visibleTracks.contains(track) },
                                set: { isOn in
                                    if isOn { visibleTracks.insert(track) }
                                    else { visibleTracks.remove(track) }
                                }
                            ))
                            .tint(Color.g2pAccent)
                        }
                    }
                }
            }
            .listStyle(.insetGrouped)
            .scrollContentBackground(.hidden)
            .background(Color.g2pBg)
            .navigationTitle("Tracks")
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .topBarLeading) {
                    Button("All") { visibleTracks = Set(SequenceTrack.allCases) }
                }
                ToolbarItem(placement: .topBarTrailing) {
                    Button("Done") { dismiss() }
                }
            }
        }
    }
}
