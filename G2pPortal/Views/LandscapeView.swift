//
//  G2pPortalApp.swift
//  G2pPortal
//
//  Created by Abrar Hamim on 22/4/26.
//

import SwiftUI
import Charts

struct LandscapeView: View {
    @Bindable var viewModel: ProteinViewModel

    var body: some View {
        NavigationStack {
            if viewModel.features.isEmpty {
                EmptyStateView(icon: "chart.xyaxis.line", title: "No Data",
                               message: "Load a protein from the Search tab to view variant landscape")
            } else {
                ScrollView {
                    VStack(spacing: 20) {
                        summaryCards
                        ssCompositionDonut
                        asaPercentageWall
                        pLDDTHistogram
                        hydropathyLineChart
                        topPocketsBar
                        if !viewModel.isoformMappings.isEmpty {
                            isoformPDBChart
                        }
                        if !viewModel.gnomadVariants.isEmpty {
                            gnomadDonut
                            alleleFrequencyHistogram
                            variantHotspotsBar
                        }
                        if !viewModel.clinvarVariants.isEmpty {
                            clinvarDonut
                        }
                        if !viewModel.gnomadVariants.isEmpty || !viewModel.clinvarVariants.isEmpty {
                            domainVariantBreakdown
                        }
                        scatterPlotSection
                        ramachandranSection
                        densitySection
                    }
                    .padding(16)
                }
                .background(Color.g2pBg)
                .navigationTitle("Variant Landscape")
                .navigationBarTitleDisplayMode(.inline)
            }
        }
    }

    // MARK: - Summary Cards

    private var summaryCards: some View {
        LazyVGrid(columns: [GridItem(.flexible()), GridItem(.flexible())], spacing: 12) {
            StatsCardView(
                title: "Alpha-Helix", value: "\(viewModel.helixCount)",
                subtitle: "\(pct(viewModel.helixCount))% of residues", color: .g2pPink
            )
            StatsCardView(
                title: "Beta-Sheet", value: "\(viewModel.sheetCount)",
                subtitle: "\(pct(viewModel.sheetCount))% of residues", color: .g2pCyan
            )
            StatsCardView(
                title: "Coil", value: "\(viewModel.coilCount)",
                subtitle: "\(pct(viewModel.coilCount))% of residues", color: .g2pTextMuted
            )
            StatsCardView(
                title: "Buried (ASA<20)", value: "\(viewModel.buriedCount)",
                subtitle: "\(pct(viewModel.buriedCount))% of residues", color: .g2pPurple
            )
            StatsCardView(
                title: "Exposed (ASA>80)", value: "\(viewModel.exposedCount)",
                subtitle: "\(pct(viewModel.exposedCount))% of residues", color: .g2pWarning
            )
            StatsCardView(
                title: "Disulfide Bonds", value: "\(viewModel.disulfidePairs.count)",
                subtitle: "unique pairs", color: .g2pOrange
            )
            StatsCardView(
                title: "Druggable Pockets", value: "\(viewModel.uniquePocketCount)",
                subtitle: "fpocket predicted", color: .g2pSuccess
            )
            StatsCardView(
                title: "Phosphorylation", value: "\(viewModel.phosphorylationCount)",
                subtitle: "sites detected", color: .g2pAccent
            )
        }
    }

    // MARK: - Scatter Plot: pLDDT vs ASA

    private var scatterPlotSection: some View {
        VStack(alignment: .leading, spacing: 8) {
            Text("pLDDT vs Accessible Surface Area")
                .font(.headline)
                .foregroundStyle(.white)

            ZStack {
                Canvas { context, size in
                    let features = viewModel.features
                    let maxASA = viewModel.maxASA
                    let pad: CGFloat = 32

                    // Quadrant labels
                    let quadrants: [(String, CGPoint)] = [
                        ("BURIED\nCONFIDENT", CGPoint(x: pad + 30, y: pad + 15)),
                        ("EXPOSED\nCONFIDENT", CGPoint(x: size.width - pad - 40, y: pad + 15)),
                        ("BURIED\nLOW CONF", CGPoint(x: pad + 30, y: size.height - pad - 15)),
                        ("DISORDERED", CGPoint(x: size.width - pad - 40, y: size.height - pad - 15)),
                    ]
                    for (label, pos) in quadrants {
                        context.draw(
                            Text(label).font(.system(size: 8)).foregroundStyle(.white.opacity(0.2)),
                            at: pos
                        )
                    }

                    // Grid lines
                    let midX = pad + (size.width - 2 * pad) * 0.5
                    let midY = pad + (size.height - 2 * pad) * 0.5
                    var hLine = Path()
                    hLine.move(to: CGPoint(x: pad, y: midY))
                    hLine.addLine(to: CGPoint(x: size.width - pad, y: midY))
                    context.stroke(hLine, with: .color(.white.opacity(0.1)), lineWidth: 0.5)
                    var vLine = Path()
                    vLine.move(to: CGPoint(x: midX, y: pad))
                    vLine.addLine(to: CGPoint(x: midX, y: size.height - pad))
                    context.stroke(vLine, with: .color(.white.opacity(0.1)), lineWidth: 0.5)

                    // Data points
                    for f in features {
                        guard let asa = f.accessibleSurfaceArea, let plddt = f.pLDDT else { continue }
                        let x = pad + CGFloat(asa / maxASA) * (size.width - 2 * pad)
                        let y = size.height - pad - CGFloat(plddt / 100) * (size.height - 2 * pad)
                        let dotSize: CGFloat = (f.activeSite != nil || f.bindingSite != nil) ? 6 : 3
                        let color: Color = f.activeSite != nil ? .g2pDanger :
                                           f.bindingSite != nil ? .g2pPurple :
                                           Color.pLDDTColor(plddt)
                        let rect = CGRect(x: x - dotSize/2, y: y - dotSize/2, width: dotSize, height: dotSize)
                        context.fill(Path(ellipseIn: rect), with: .color(color.opacity(0.7)))
                    }

                    // Axis labels
                    context.draw(Text("ASA").font(.system(size: 10)).foregroundStyle(.white.opacity(0.5)),
                                 at: CGPoint(x: size.width / 2, y: size.height - 4))
                    context.draw(Text("pLDDT").font(.system(size: 10)).foregroundStyle(.white.opacity(0.5)),
                                 at: CGPoint(x: 12, y: size.height / 2))
                }
                .frame(height: 280)
            }
            .padding(8)
            .background(Color.g2pCard)
            .clipShape(RoundedRectangle(cornerRadius: 12))
        }
    }

    // MARK: - Ramachandran Plot

    private var ramachandranSection: some View {
        VStack(alignment: .leading, spacing: 8) {
            Text("Ramachandran Plot (Phi-Psi)")
                .font(.headline)
                .foregroundStyle(.white)

            Canvas { context, size in
                let pad: CGFloat = 32

                // Axes
                var xAxis = Path()
                xAxis.move(to: CGPoint(x: pad, y: size.height / 2))
                xAxis.addLine(to: CGPoint(x: size.width - pad, y: size.height / 2))
                context.stroke(xAxis, with: .color(.white.opacity(0.15)), lineWidth: 0.5)

                var yAxis = Path()
                yAxis.move(to: CGPoint(x: size.width / 2, y: pad))
                yAxis.addLine(to: CGPoint(x: size.width / 2, y: size.height - pad))
                context.stroke(yAxis, with: .color(.white.opacity(0.15)), lineWidth: 0.5)

                // Labels
                context.draw(Text("Phi").font(.system(size: 10)).foregroundStyle(.white.opacity(0.5)),
                             at: CGPoint(x: size.width / 2, y: size.height - 4))
                context.draw(Text("Psi").font(.system(size: 10)).foregroundStyle(.white.opacity(0.5)),
                             at: CGPoint(x: 12, y: size.height / 2))

                for label in ["-180", "0", "180"] {
                    let val = Double(label)!
                    let xPos = pad + CGFloat((val + 180) / 360) * (size.width - 2 * pad)
                    context.draw(Text(label).font(.system(size: 7)).foregroundStyle(.white.opacity(0.3)),
                                 at: CGPoint(x: xPos, y: size.height - pad + 10))
                    let yPos = size.height - pad - CGFloat((val + 180) / 360) * (size.height - 2 * pad)
                    context.draw(Text(label).font(.system(size: 7)).foregroundStyle(.white.opacity(0.3)),
                                 at: CGPoint(x: pad - 12, y: yPos))
                }

                // Data points
                for f in viewModel.features {
                    guard let phi = f.phiAngle, let psi = f.psiAngle else { continue }
                    let x = pad + CGFloat((phi + 180) / 360) * (size.width - 2 * pad)
                    let y = size.height - pad - CGFloat((psi + 180) / 360) * (size.height - 2 * pad)
                    let color = Color.ssColor(f.ssLetter)
                    let rect = CGRect(x: x - 1.5, y: y - 1.5, width: 3, height: 3)
                    context.fill(Path(ellipseIn: rect), with: .color(color.opacity(0.6)))
                }
            }
            .frame(height: 300)
            .padding(8)
            .background(Color.g2pCard)
            .clipShape(RoundedRectangle(cornerRadius: 12))

            // Legend
            HStack(spacing: 16) {
                legendDot(color: .g2pPink, label: "Helix")
                legendDot(color: .g2pCyan, label: "Sheet")
                legendDot(color: .g2pTextMuted, label: "Coil")
            }
            .font(.caption2)
        }
    }

    // MARK: - Hotspot Density

    private var densitySection: some View {
        VStack(alignment: .leading, spacing: 8) {
            Text("Feature Density (window=20)")
                .font(.headline)
                .foregroundStyle(.white)

            Canvas { context, size in
                let features = viewModel.features
                let count = features.count
                guard count > 0 else { return }
                let windowSize = 20
                let pad: CGFloat = 8

                func density(test: (ProteinFeature) -> Bool) -> [CGFloat] {
                    (0..<count).map { i in
                        let lo = max(0, i - windowSize / 2)
                        let hi = min(count - 1, i + windowSize / 2)
                        let hits = (lo...hi).filter { test(features[$0]) }.count
                        return CGFloat(hits) / CGFloat(hi - lo + 1)
                    }
                }

                let disulfideDens = density { $0.disulfideBond != nil }
                let functionalDens = density { $0.hasFunctionalSite }
                let ptmDens = density { $0.hasPTM }

                func drawLine(_ data: [CGFloat], color: Color) {
                    guard data.count > 1 else { return }
                    var path = Path()
                    for (i, val) in data.enumerated() {
                        let x = pad + CGFloat(i) / CGFloat(count - 1) * (size.width - 2 * pad)
                        let y = size.height - pad - val * (size.height - 2 * pad)
                        if i == 0 { path.move(to: CGPoint(x: x, y: y)) }
                        else { path.addLine(to: CGPoint(x: x, y: y)) }
                    }
                    context.stroke(path, with: .color(color), lineWidth: 1.5)
                }

                drawLine(disulfideDens, color: .g2pOrange)
                drawLine(functionalDens, color: .g2pPurple)
                drawLine(ptmDens, color: .g2pSuccess)
            }
            .frame(height: 120)
            .padding(8)
            .background(Color.g2pCard)
            .clipShape(RoundedRectangle(cornerRadius: 12))

            HStack(spacing: 16) {
                legendDot(color: .g2pOrange, label: "Disulfide")
                legendDot(color: .g2pPurple, label: "Functional")
                legendDot(color: .g2pSuccess, label: "PTM")
            }
            .font(.caption2)
        }
    }

    // MARK: - Secondary Structure Donut

    private struct DonutSlice: Identifiable {
        let id = UUID()
        let label: String
        let value: Int
        let color: Color
    }

    private var ssCompositionDonut: some View {
        let total = max(viewModel.helixCount + viewModel.sheetCount + viewModel.coilCount, 1)
        let slices = [
            DonutSlice(label: "Helix", value: viewModel.helixCount, color: .g2pPink),
            DonutSlice(label: "Sheet", value: viewModel.sheetCount, color: .g2pCyan),
            DonutSlice(label: "Coil", value: viewModel.coilCount, color: .g2pTextMuted)
        ]
        return chartCard(title: "Secondary Structure Composition") {
            HStack(spacing: 16) {
                Chart(slices) { slice in
                    SectorMark(
                        angle: .value("Count", slice.value),
                        innerRadius: .ratio(0.6),
                        angularInset: 2
                    )
                    .cornerRadius(4)
                    .foregroundStyle(slice.color)
                }
                .frame(width: 140, height: 140)
                .chartBackground { proxy in
                    GeometryReader { geo in
                        if let frame = proxy.plotFrame.map({ geo[$0] }) {
                            VStack(spacing: 0) {
                                Text("\(total)")
                                    .font(.system(.title2, design: .monospaced, weight: .bold))
                                    .foregroundStyle(.white)
                                Text("residues")
                                    .font(.caption2)
                                    .foregroundStyle(Color.g2pTextMuted)
                            }
                            .position(x: frame.midX, y: frame.midY)
                        }
                    }
                }

                VStack(alignment: .leading, spacing: 8) {
                    ForEach(slices) { slice in
                        donutLegendRow(label: slice.label, value: slice.value, total: total, color: slice.color)
                    }
                }
            }
        }
    }

    // MARK: - ASA Percentage Wall (stacked horizontal bar)

    private var asaPercentageWall: some View {
        let buried = viewModel.buriedCount
        let exposed = viewModel.exposedCount
        let partial = max(viewModel.features.count - buried - exposed, 0)
        let total = max(viewModel.features.count, 1)
        let segments: [(label: String, count: Int, color: Color)] = [
            ("Buried (<20Å²)", buried, .g2pPurple),
            ("Partial (20–80Å²)", partial, .g2pCyan),
            ("Exposed (>80Å²)", exposed, .g2pWarning)
        ]
        return chartCard(title: "Solvent Accessibility") {
            VStack(spacing: 8) {
                GeometryReader { geo in
                    HStack(spacing: 1) {
                        ForEach(segments, id: \.label) { seg in
                            Rectangle()
                                .fill(seg.color)
                                .frame(width: max(geo.size.width * CGFloat(seg.count) / CGFloat(total) - 1, 0))
                        }
                    }
                    .clipShape(RoundedRectangle(cornerRadius: 6))
                }
                .frame(height: 28)

                VStack(spacing: 4) {
                    ForEach(segments, id: \.label) { seg in
                        donutLegendRow(label: seg.label, value: seg.count, total: total, color: seg.color)
                    }
                }
            }
        }
    }

    // MARK: - pLDDT Distribution Histogram

    private struct ConfidenceBucket: Identifiable {
        let id = UUID()
        let label: String
        let count: Int
        let color: Color
    }

    private var pLDDTHistogram: some View {
        let veryHigh = viewModel.features.filter { ($0.pLDDT ?? 0) >= 90 }.count
        let confident = viewModel.features.filter { let v = $0.pLDDT ?? 0; return v >= 70 && v < 90 }.count
        let low = viewModel.features.filter { let v = $0.pLDDT ?? 0; return v >= 50 && v < 70 }.count
        let veryLow = viewModel.features.filter { ($0.pLDDT ?? 0) < 50 && ($0.pLDDT != nil) }.count
        let buckets = [
            ConfidenceBucket(label: "Very high (≥90)", count: veryHigh, color: .g2pAccent),
            ConfidenceBucket(label: "Confident (70–90)", count: confident, color: .g2pSuccess),
            ConfidenceBucket(label: "Low (50–70)", count: low, color: .g2pWarning),
            ConfidenceBucket(label: "Very low (<50)", count: veryLow, color: .g2pDanger)
        ]
        return chartCard(title: "pLDDT Confidence Distribution") {
            Chart(buckets) { b in
                BarMark(
                    x: .value("Band", b.label),
                    y: .value("Count", b.count)
                )
                .foregroundStyle(b.color)
                .cornerRadius(4)
                .annotation(position: .top) {
                    Text("\(b.count)")
                        .font(.system(.caption2, design: .monospaced))
                        .foregroundStyle(.white)
                }
            }
            .frame(height: 180)
            .chartXAxis {
                AxisMarks(values: .automatic) { _ in
                    AxisValueLabel()
                        .font(.system(size: 8))
                        .foregroundStyle(Color.g2pTextMuted)
                }
            }
            .chartYAxis {
                AxisMarks(values: .automatic) { _ in
                    AxisGridLine().foregroundStyle(Color.white.opacity(0.05))
                    AxisValueLabel()
                        .font(.caption2)
                        .foregroundStyle(Color.g2pTextMuted)
                }
            }
        }
    }

    // MARK: - gnomAD Variant Type Donut

    private var gnomadDonut: some View {
        let grouped = Dictionary(grouping: viewModel.gnomadVariants, by: \.type)
        let slices = VariantType.allCases.compactMap { type -> DonutSlice? in
            guard let count = grouped[type]?.count, count > 0 else { return nil }
            return DonutSlice(label: type.rawValue, value: count, color: gnomadTypeColor(type))
        }
        let total = slices.reduce(0) { $0 + $1.value }
        return chartCard(title: "gnomAD Variant Types") {
            HStack(spacing: 16) {
                Chart(slices) { slice in
                    SectorMark(
                        angle: .value("Count", slice.value),
                        innerRadius: .ratio(0.6),
                        angularInset: 2
                    )
                    .cornerRadius(4)
                    .foregroundStyle(slice.color)
                }
                .frame(width: 140, height: 140)
                .chartBackground { proxy in
                    GeometryReader { geo in
                        if let frame = proxy.plotFrame.map({ geo[$0] }) {
                            VStack(spacing: 0) {
                                Text("\(total)")
                                    .font(.system(.title2, design: .monospaced, weight: .bold))
                                    .foregroundStyle(.white)
                                Text("variants")
                                    .font(.caption2)
                                    .foregroundStyle(Color.g2pTextMuted)
                            }
                            .position(x: frame.midX, y: frame.midY)
                        }
                    }
                }

                VStack(alignment: .leading, spacing: 6) {
                    ForEach(slices) { slice in
                        donutLegendRow(label: slice.label, value: slice.value, total: total, color: slice.color)
                    }
                }
            }
        }
    }

    private func gnomadTypeColor(_ t: VariantType) -> Color {
        switch t {
        case .missense: return Color(red: 0.4, green: 0.6, blue: 0.95)
        case .nonsense: return .g2pDanger
        case .frameshift: return .g2pPurple
        case .synonymous: return .g2pSuccess
        case .inFrameIndel: return .g2pCyan
        case .startLost, .stopLost: return .g2pOrange
        case .other: return .g2pTextMuted
        }
    }

    // MARK: - ClinVar Pathogenicity Donut

    private var clinvarDonut: some View {
        let grouped = Dictionary(grouping: viewModel.clinvarVariants) { $0.clinicalSignificance ?? .other }
        let order: [ClinicalSignificance] = [.pathogenicLikely, .uncertain, .conflicting, .benignLikely, .other]
        let slices = order.compactMap { cs -> DonutSlice? in
            guard let count = grouped[cs]?.count, count > 0 else { return nil }
            return DonutSlice(label: cs.displayName, value: count, color: clinvarCSColor(cs))
        }
        let total = slices.reduce(0) { $0 + $1.value }
        return chartCard(title: "ClinVar Pathogenicity") {
            HStack(spacing: 16) {
                Chart(slices) { slice in
                    SectorMark(
                        angle: .value("Count", slice.value),
                        innerRadius: .ratio(0.6),
                        angularInset: 2
                    )
                    .cornerRadius(4)
                    .foregroundStyle(slice.color)
                }
                .frame(width: 140, height: 140)
                .chartBackground { proxy in
                    GeometryReader { geo in
                        if let frame = proxy.plotFrame.map({ geo[$0] }) {
                            VStack(spacing: 0) {
                                Text("\(total)")
                                    .font(.system(.title2, design: .monospaced, weight: .bold))
                                    .foregroundStyle(.white)
                                Text("variants")
                                    .font(.caption2)
                                    .foregroundStyle(Color.g2pTextMuted)
                            }
                            .position(x: frame.midX, y: frame.midY)
                        }
                    }
                }

                VStack(alignment: .leading, spacing: 6) {
                    ForEach(slices) { slice in
                        donutLegendRow(label: slice.label, value: slice.value, total: total, color: slice.color)
                    }
                }
            }
        }
    }

    private func clinvarCSColor(_ cs: ClinicalSignificance) -> Color {
        switch cs {
        case .pathogenicLikely: return .g2pDanger
        case .benignLikely: return .g2pSuccess
        case .uncertain: return .g2pWarning
        case .conflicting: return .g2pPurple
        case .other: return .g2pTextMuted
        }
    }

    // MARK: - Variant Hotspots Bar Chart

    private struct HotspotEntry: Identifiable {
        let id = UUID()
        let position: Int
        let gnomadCount: Int
        let clinvarCount: Int
        var total: Int { gnomadCount + clinvarCount }
    }

    private var variantHotspotsBar: some View {
        let gnomadByPos = Dictionary(grouping: viewModel.gnomadVariants, by: \.proteinPosition).mapValues(\.count)
        let clinvarByPos = Dictionary(grouping: viewModel.clinvarVariants, by: \.proteinPosition).mapValues(\.count)
        let allPositions = Set(gnomadByPos.keys).union(clinvarByPos.keys)
        let hotspots = allPositions.map {
            HotspotEntry(position: $0, gnomadCount: gnomadByPos[$0] ?? 0, clinvarCount: clinvarByPos[$0] ?? 0)
        }
        .sorted { $0.total > $1.total }
        .prefix(10)

        return chartCard(title: "Top 10 Variant Hotspots") {
            Chart {
                ForEach(Array(hotspots), id: \.id) { entry in
                    BarMark(
                        x: .value("Position", "\(entry.position)"),
                        y: .value("Count", entry.gnomadCount)
                    )
                    .foregroundStyle(by: .value("Source", "gnomAD"))

                    BarMark(
                        x: .value("Position", "\(entry.position)"),
                        y: .value("Count", entry.clinvarCount)
                    )
                    .foregroundStyle(by: .value("Source", "ClinVar"))
                }
            }
            .chartForegroundStyleScale([
                "gnomAD": Color(red: 0.4, green: 0.6, blue: 0.95),
                "ClinVar": Color(red: 0.96, green: 0.62, blue: 0.043)
            ])
            .frame(height: 220)
            .chartXAxis {
                AxisMarks(values: .automatic) { _ in
                    AxisValueLabel()
                        .font(.system(size: 8, design: .monospaced))
                        .foregroundStyle(Color.g2pTextMuted)
                }
            }
            .chartYAxis {
                AxisMarks(values: .automatic) { _ in
                    AxisGridLine().foregroundStyle(Color.white.opacity(0.05))
                    AxisValueLabel()
                        .font(.caption2)
                        .foregroundStyle(Color.g2pTextMuted)
                }
            }
            .chartLegend(position: .bottom, alignment: .center)
        }
    }

    // MARK: - Hydropathy Line Chart

    private struct HydroPoint: Identifiable {
        let id = UUID()
        let position: Int
        let value: Double
    }

    private var hydropathyLineChart: some View {
        let points = viewModel.features.compactMap { f -> HydroPoint? in
            guard let h = f.hydropathy else { return nil }
            return HydroPoint(position: f.residueId, value: h)
        }
        return chartCard(title: "Hydropathy (Kyte-Doolittle)") {
            Chart {
                ForEach(points) { p in
                    AreaMark(
                        x: .value("Position", p.position),
                        yStart: .value("Zero", 0),
                        yEnd: .value("Hydropathy", p.value)
                    )
                    .foregroundStyle(p.value >= 0 ? Color.g2pWarning.opacity(0.3) : Color.g2pCyan.opacity(0.3))
                }
                ForEach(points) { p in
                    LineMark(
                        x: .value("Position", p.position),
                        y: .value("Hydropathy", p.value)
                    )
                    .foregroundStyle(.white.opacity(0.5))
                    .lineStyle(StrokeStyle(lineWidth: 0.6))
                }
                RuleMark(y: .value("Zero", 0))
                    .foregroundStyle(.white.opacity(0.2))
                    .lineStyle(StrokeStyle(lineWidth: 0.5, dash: [3, 3]))
            }
            .frame(height: 160)
            .chartXAxis {
                AxisMarks(values: .automatic) { _ in
                    AxisGridLine().foregroundStyle(Color.white.opacity(0.05))
                    AxisValueLabel().font(.caption2).foregroundStyle(Color.g2pTextMuted)
                }
            }
            .chartYAxis {
                AxisMarks(values: .automatic) { _ in
                    AxisGridLine().foregroundStyle(Color.white.opacity(0.05))
                    AxisValueLabel().font(.caption2).foregroundStyle(Color.g2pTextMuted)
                }
            }

            HStack(spacing: 16) {
                legendDot(color: .g2pWarning, label: "Hydrophobic (>0)")
                legendDot(color: .g2pCyan, label: "Hydrophilic (<0)")
            }
            .font(.caption2)
            .padding(.top, 6)
        }
    }

    // MARK: - Top Druggable Pockets

    private var topPocketsBar: some View {
        let pockets = Array(viewModel.fpocketInfos.prefix(8))
        guard !pockets.isEmpty else {
            return AnyView(EmptyView())
        }
        return AnyView(chartCard(title: "Top Druggable Pockets (fpocket)") {
            Chart {
                ForEach(pockets) { p in
                    BarMark(
                        x: .value("Score", p.druggabilityScore),
                        y: .value("Pocket", "P\(p.pocketNumber)")
                    )
                    .foregroundStyle(pocketColor(p.druggabilityScore))
                    .annotation(position: .trailing) {
                        Text(String(format: "%.2f", p.druggabilityScore))
                            .font(.system(.caption2, design: .monospaced))
                            .foregroundStyle(.white)
                    }
                }
                RuleMark(x: .value("Threshold", 0.5))
                    .foregroundStyle(.white.opacity(0.2))
                    .lineStyle(StrokeStyle(lineWidth: 0.6, dash: [3, 3]))
                    .annotation(position: .top, alignment: .leading) {
                        Text("0.5 threshold").font(.caption2).foregroundStyle(Color.g2pTextMuted)
                    }
            }
            .frame(height: CGFloat(pockets.count) * 28 + 40)
            .chartXScale(domain: 0...1)
            .chartXAxis {
                AxisMarks(values: [0, 0.25, 0.5, 0.75, 1.0]) { _ in
                    AxisGridLine().foregroundStyle(Color.white.opacity(0.05))
                    AxisValueLabel().font(.caption2).foregroundStyle(Color.g2pTextMuted)
                }
            }
            .chartYAxis {
                AxisMarks { _ in
                    AxisValueLabel()
                        .font(.system(.caption2, design: .monospaced))
                        .foregroundStyle(Color.g2pTextMuted)
                }
            }
        })
    }

    private func pocketColor(_ score: Double) -> Color {
        if score >= 0.7 { return .g2pSuccess }
        if score >= 0.5 { return .g2pWarning }
        return .g2pTextMuted
    }

    // MARK: - Isoform PDB Coverage

    private struct IsoformPDBEntry: Identifiable {
        let id = UUID()
        let isoform: String
        let experimentalCount: Int
        let predictedCount: Int  // AlphaFold predicted, always 1 for now
        let isCanonical: Bool
    }

    private var isoformPDBChart: some View {
        let entries = viewModel.isoformMappings.map {
            IsoformPDBEntry(
                isoform: $0.cleanIsoformId,
                experimentalCount: $0.pdbIds.count,
                // AlphaFold has predicted models for nearly all human UniProt entries
                // including most alternative isoforms — assume 1 unless proven otherwise.
                predictedCount: 1,
                isCanonical: $0.isCanonical
            )
        }
        .sorted { ($0.experimentalCount + $0.predictedCount) > ($1.experimentalCount + $1.predictedCount) }
        return chartCard(title: "Structures per Isoform") {
            Chart {
                ForEach(entries) { e in
                    BarMark(
                        x: .value("Count", e.experimentalCount),
                        y: .value("Isoform", e.isoform)
                    )
                    .foregroundStyle(by: .value("Source", "Experimental (PDB)"))
                    .annotation(position: .trailing, alignment: .leading, spacing: 4) {
                        if e.experimentalCount > 0 {
                            Text("\(e.experimentalCount)")
                                .font(.system(.caption2, design: .monospaced))
                                .foregroundStyle(.white)
                        }
                    }

                    BarMark(
                        x: .value("Count", e.predictedCount),
                        y: .value("Isoform", e.isoform)
                    )
                    .foregroundStyle(by: .value("Source", "Predicted (AlphaFold)"))
                }
            }
            .chartForegroundStyleScale([
                "Experimental (PDB)": Color.g2pAccent,
                "Predicted (AlphaFold)": Color.g2pPurple.opacity(0.6)
            ])
            .frame(height: CGFloat(entries.count) * 30 + 60)
            .chartXAxis {
                AxisMarks(values: .automatic) { _ in
                    AxisGridLine().foregroundStyle(Color.white.opacity(0.05))
                    AxisValueLabel().font(.caption2).foregroundStyle(Color.g2pTextMuted)
                }
            }
            .chartYAxis {
                AxisMarks { _ in
                    AxisValueLabel()
                        .font(.system(.caption2, design: .monospaced))
                        .foregroundStyle(Color.g2pTextMuted)
                }
            }
            .chartLegend(position: .bottom, alignment: .center)

            Text("Experimental structures are usually only solved for the canonical isoform. AlphaFold provides predicted models for the rest.")
                .font(.caption2)
                .foregroundStyle(Color.g2pTextMuted.opacity(0.7))
                .padding(.top, 6)
        }
    }

    // MARK: - Allele Frequency Histogram

    private struct AFBucket: Identifiable {
        let id = UUID()
        let label: String
        let count: Int
    }

    private var alleleFrequencyHistogram: some View {
        let bins: [(label: String, range: Range<Double>)] = [
            ("ultra rare\n<1e-5", 0..<1e-5),
            ("very rare\n1e-5–1e-4", 1e-5..<1e-4),
            ("rare\n1e-4–1e-3", 1e-4..<1e-3),
            ("low\n1e-3–1e-2", 1e-3..<1e-2),
            ("common\n>1e-2", 1e-2..<2.0)
        ]
        let buckets = bins.map { bin in
            let count = viewModel.gnomadVariants.filter {
                guard let af = $0.alleleFreq, af > 0 else { return false }
                return bin.range.contains(af)
            }.count
            return AFBucket(label: bin.label, count: count)
        }
        return chartCard(title: "gnomAD Allele Frequency Distribution") {
            Chart(buckets) { b in
                BarMark(
                    x: .value("Bucket", b.label),
                    y: .value("Count", b.count)
                )
                .foregroundStyle(
                    LinearGradient(
                        colors: [.g2pPurple, .g2pAccent],
                        startPoint: .bottom, endPoint: .top
                    )
                )
                .cornerRadius(4)
                .annotation(position: .top) {
                    Text("\(b.count)")
                        .font(.system(.caption2, design: .monospaced))
                        .foregroundStyle(.white)
                }
            }
            .frame(height: 180)
            .chartXAxis {
                AxisMarks(values: .automatic) { _ in
                    AxisValueLabel().font(.system(size: 7)).foregroundStyle(Color.g2pTextMuted)
                }
            }
            .chartYAxis {
                AxisMarks(values: .automatic) { _ in
                    AxisGridLine().foregroundStyle(Color.white.opacity(0.05))
                    AxisValueLabel().font(.caption2).foregroundStyle(Color.g2pTextMuted)
                }
            }
        }
    }

    // MARK: - Per-Domain Variant Breakdown

    private struct DomainVariantEntry: Identifiable {
        let id = UUID()
        let domain: String
        let gnomadCount: Int
        let clinvarCount: Int
    }

    private var domainVariantBreakdown: some View {
        // Build domain → (start, end) ranges from features
        var domainRanges: [(name: String, start: Int, end: Int)] = []
        var currentName: String?
        var currentStart: Int?
        for f in viewModel.features {
            if let ann = f.domainAnnotation {
                let cleaned = cleanLabelForDomain(ann)
                if cleaned == currentName {
                    continue
                }
                if let name = currentName, let s = currentStart {
                    domainRanges.append((name, s, f.residueId - 1))
                }
                currentName = cleaned
                currentStart = f.residueId
            } else {
                if let name = currentName, let s = currentStart {
                    domainRanges.append((name, s, f.residueId - 1))
                }
                currentName = nil
                currentStart = nil
            }
        }
        if let name = currentName, let s = currentStart, let last = viewModel.features.last {
            domainRanges.append((name, s, last.residueId))
        }

        // Aggregate variants by domain (top-level name only, merge duplicates)
        var byName: [String: (gnomad: Int, clinvar: Int)] = [:]
        for d in domainRanges {
            let g = viewModel.gnomadVariants.filter { $0.proteinPosition >= d.start && $0.proteinPosition <= d.end }.count
            let c = viewModel.clinvarVariants.filter { $0.proteinPosition >= d.start && $0.proteinPosition <= d.end }.count
            let cur = byName[d.name] ?? (0, 0)
            byName[d.name] = (cur.gnomad + g, cur.clinvar + c)
        }

        let entries = byName.map {
            DomainVariantEntry(domain: $0.key, gnomadCount: $0.value.gnomad, clinvarCount: $0.value.clinvar)
        }
        .filter { $0.gnomadCount + $0.clinvarCount > 0 }
        .sorted { ($0.gnomadCount + $0.clinvarCount) > ($1.gnomadCount + $1.clinvarCount) }
        .prefix(8)

        guard !entries.isEmpty else { return AnyView(EmptyView()) }

        return AnyView(chartCard(title: "Variants per Domain") {
            Chart {
                ForEach(Array(entries), id: \.id) { e in
                    BarMark(
                        x: .value("Count", e.gnomadCount),
                        y: .value("Domain", e.domain)
                    )
                    .foregroundStyle(by: .value("Source", "gnomAD"))

                    BarMark(
                        x: .value("Count", e.clinvarCount),
                        y: .value("Domain", e.domain)
                    )
                    .foregroundStyle(by: .value("Source", "ClinVar"))
                }
            }
            .chartForegroundStyleScale([
                "gnomAD": Color(red: 0.4, green: 0.6, blue: 0.95),
                "ClinVar": Color(red: 0.96, green: 0.62, blue: 0.043)
            ])
            .frame(height: CGFloat(entries.count) * 32 + 60)
            .chartXAxis {
                AxisMarks(values: .automatic) { _ in
                    AxisGridLine().foregroundStyle(Color.white.opacity(0.05))
                    AxisValueLabel().font(.caption2).foregroundStyle(Color.g2pTextMuted)
                }
            }
            .chartYAxis {
                AxisMarks { _ in
                    AxisValueLabel()
                        .font(.system(size: 9))
                        .foregroundStyle(Color.g2pTextMuted)
                }
            }
            .chartLegend(position: .bottom, alignment: .center)
        })
    }

    private func cleanLabelForDomain(_ raw: String) -> String {
        var s = raw
        if let semi = s.firstIndex(of: ";") { s = String(s[..<semi]) }
        s = s.trimmingCharacters(in: .whitespaces)
        if let lastSpace = s.lastIndex(of: " ") {
            let suffix = String(s[s.index(after: lastSpace)...])
            if Int(suffix) != nil { s = String(s[..<lastSpace]) }
        }
        return s.trimmingCharacters(in: .whitespaces)
    }

    // MARK: - Reusable

    private func chartCard<Content: View>(title: String, @ViewBuilder content: () -> Content) -> some View {
        VStack(alignment: .leading, spacing: 8) {
            Text(title)
                .font(.headline)
                .foregroundStyle(.white)
            content()
                .padding(12)
                .frame(maxWidth: .infinity)
                .background(Color.g2pCard)
                .clipShape(RoundedRectangle(cornerRadius: 12))
        }
    }

    private func donutLegendRow(label: String, value: Int, total: Int, color: Color) -> some View {
        HStack(spacing: 6) {
            Circle()
                .fill(color)
                .frame(width: 8, height: 8)
            Text(label)
                .font(.caption2)
                .foregroundStyle(Color.g2pTextMuted)
            Spacer()
            Text("\(value)")
                .font(.system(.caption2, design: .monospaced, weight: .semibold))
                .foregroundStyle(.white)
            Text("\(String(format: "%.1f", total > 0 ? Double(value) / Double(total) * 100 : 0))%")
                .font(.caption2)
                .foregroundStyle(Color.g2pTextMuted.opacity(0.7))
                .frame(width: 42, alignment: .trailing)
        }
    }

    // MARK: - Helpers

    private func pct(_ count: Int) -> String {
        guard !viewModel.features.isEmpty else { return "0" }
        return String(format: "%.1f", Double(count) / Double(viewModel.features.count) * 100)
    }

    private func legendDot(color: Color, label: String) -> some View {
        HStack(spacing: 4) {
            Circle().fill(color).frame(width: 8, height: 8)
            Text(label).foregroundStyle(Color.g2pTextMuted)
        }
    }
}
