//
//  G2pPortalApp.swift
//  G2pPortal
//
//  Created by Abrar Hamim on 22/4/26.
//

import Foundation
import Observation

@Observable
class ProteinViewModel {
    // Input
    var geneName: String = "LDLR"
    var uniprotId: String = "P01130"

    // Data
    var features: [ProteinFeature] = []
    var isoformMappings: [IsoformMapping] = []
    var alignment: IsoformAlignment?
    var gnomadVariants: [Variant] = []
    var clinvarVariants: [Variant] = []

    // UI state
    var isLoading = false
    var errorMessage: String?
    var selectedTab = 0
    var selectedResidue: ProteinFeature?
    var showResidueDetail = false
    var highlightedResidues: Set<Int> = []
    /// True when the most recent load was served from the local cache (no API call).
    var loadedFromCache = false

    // Recent searches
    var recentSearches: [RecentSearch] = []

    private let service = G2PService()

    init() {
        loadRecentSearches()
    }

    // MARK: - Data loading

    func loadProtein(gene: String, uniprot: String) async {
        geneName = gene.uppercased()
        uniprotId = uniprot
        isLoading = true
        errorMessage = nil
        highlightedResidues = []
        features = []
        isoformMappings = []
        alignment = nil
        gnomadVariants = []
        clinvarVariants = []
        loadedFromCache = await service.isProteinCached(gene: geneName, uniprot: uniprotId)

        do {
            async let featuresTask = service.fetchProteinFeatures(gene: geneName, uniprot: uniprotId)
            async let isoformsTask = service.fetchIsoformMapping(gene: geneName, uniprot: uniprotId)
            async let gnomadTask = service.fetchGnomADVariants(gene: geneName, uniprot: uniprotId)
            async let clinvarTask = service.fetchClinVarVariants(gene: geneName)

            let (f, i, g, c) = try await (featuresTask, isoformsTask, gnomadTask, clinvarTask)
            features = f
            isoformMappings = i
            gnomadVariants = g
            clinvarVariants = c
            saveRecentSearch(gene: geneName, uniprot: uniprotId)
        } catch {
            errorMessage = error.localizedDescription
        }

        isLoading = false
    }

    func loadAlignment(canonical: String, alternative: String) async {
        do {
            alignment = try await service.fetchIsoformAlignment(
                gene: geneName, canonical: canonical, alternative: alternative
            )
        } catch {
            errorMessage = error.localizedDescription
        }
    }

    func loadOfflineSample() async {
        geneName = "LDLR"
        uniprotId = "P01130"
        isLoading = true
        errorMessage = nil
        highlightedResidues = []
        features = []
        isoformMappings = []
        alignment = nil
        gnomadVariants = []
        clinvarVariants = []
        loadedFromCache = false

        if let featURL = Bundle.main.url(forResource: "LDLR_P01130_features", withExtension: "tsv"),
           let featText = try? String(contentsOf: featURL, encoding: .utf8) {
            let rows = TSVParser.parse(featText)
            features = rows.map { ProteinFeature(from: $0) }
        }

        if let isoURL = Bundle.main.url(forResource: "LDLR_P01130_isoforms", withExtension: "tsv"),
           let isoText = try? String(contentsOf: isoURL, encoding: .utf8) {
            let rows = TSVParser.parse(isoText)
            isoformMappings = rows.map { IsoformMapping(from: $0) }
        }

        if let alignURL = Bundle.main.url(forResource: "LDLR_P01130-1_P01130-2_alignment", withExtension: "tsv"),
           let alignText = try? String(contentsOf: alignURL, encoding: .utf8) {
            let rows = TSVParser.parse(alignText)
            let alignedIdCol = rows.first?.keys.first { $0.hasPrefix("Aligned residueId") } ?? ""
            let alignedAACol = rows.first?.keys.first { $0.hasPrefix("Aligned AA") } ?? ""
            let positions = rows.map { row -> AlignmentPosition in
                let resId = Int(row["residueId"] ?? "") ?? 0
                let alignedIdStr = row[alignedIdCol] ?? ""
                return AlignmentPosition(
                    id: resId, residueId: resId,
                    aminoAcid: row["AA"] ?? "",
                    alignedResidueId: alignedIdStr.isEmpty ? nil : Int(alignedIdStr),
                    alignedAminoAcid: row[alignedAACol].flatMap { $0.isEmpty ? nil : $0 }
                )
            }
            alignment = IsoformAlignment(canonicalId: "P01130-1", alternativeId: "P01130-2", positions: positions)
        }

        isLoading = false
    }

    // MARK: - Computed stats

    var maxASA: Double {
        let m = features.compactMap(\.accessibleSurfaceArea).max() ?? 260
        // Never return 0 — it is used as a divisor in scatter/bar scaling.
        return m > 0 ? m : 260
    }

    var avgPLDDT: Double {
        let vals = features.compactMap(\.pLDDT)
        guard !vals.isEmpty else { return 0 }
        return vals.reduce(0, +) / Double(vals.count)
    }

    var helixCount: Int {
        features.filter { $0.ssLetter == "H" || $0.ssLetter == "G" }.count
    }

    var sheetCount: Int {
        features.filter { $0.ssLetter == "E" || $0.ssLetter == "B" }.count
    }

    var coilCount: Int {
        features.filter {
            guard let l = $0.ssLetter else { return false }
            return l == "C" || l == "T" || l == "S"
        }.count
    }

    var buriedCount: Int {
        features.filter { ($0.accessibleSurfaceArea ?? 999) < 20 }.count
    }

    var exposedCount: Int {
        features.filter { ($0.accessibleSurfaceArea ?? 0) > 80 }.count
    }

    var disulfidePairs: [(Int, Int)] {
        var pairs: [(Int, Int)] = []
        var seen = Set<String>()
        for f in features {
            guard let partner = f.disulfidePartner else { continue }
            let key = "\(min(f.residueId, partner))-\(max(f.residueId, partner))"
            if seen.insert(key).inserted {
                pairs.append((f.residueId, partner))
            }
        }
        return pairs
    }

    var uniquePocketCount: Int {
        Set(features.compactMap(\.fpocketNumber).compactMap { extractPocketNumber(from: $0) }).count
    }

    var phosphorylationCount: Int {
        features.filter { $0.phosphorylation != nil }.count
    }

    // MARK: - Pocket parsing

    struct PocketInfo: Identifiable, Sendable {
        let id: Int
        let pocketNumber: Int
        let meanPLDDT: Double?
        let volume: Double?
        let druggabilityScore: Double
        let residueIds: [Int]

        var residueRange: String {
            guard let first = residueIds.first, let last = residueIds.last else { return "-" }
            return "\(first)-\(last)"
        }
    }

    var fpocketInfos: [PocketInfo] {
        var pocketMap: [Int: (residueIds: [Int], druggability: Double, text: String)] = [:]

        for f in features {
            guard let text = f.fpocketNumber,
                  let num = extractPocketNumber(from: text) else { continue }
            let drug = f.fpocketDruggability ?? 0
            if pocketMap[num] == nil {
                pocketMap[num] = (residueIds: [], druggability: drug, text: text)
            }
            pocketMap[num]?.residueIds.append(f.residueId)
        }

        return pocketMap.map { (num, info) in
            PocketInfo(
                id: num,
                pocketNumber: num,
                meanPLDDT: extractValue(from: info.text, label: "Mean pLDDT"),
                volume: extractValue(from: info.text, label: "Volume"),
                druggabilityScore: extractValue(from: info.text, label: "Druggability score") ?? info.druggability,
                residueIds: info.residueIds.sorted()
            )
        }.sorted { $0.druggabilityScore > $1.druggabilityScore }
    }

    var p2rankPocketInfos: [PocketInfo] {
        var pocketMap: [Int: (residueIds: [Int], probability: Double, text: String)] = [:]

        for f in features {
            guard let text = f.p2rankNumber,
                  let num = extractPocketNumber(from: text) else { continue }
            let prob = f.p2rankProbability ?? 0
            if pocketMap[num] == nil {
                pocketMap[num] = (residueIds: [], probability: prob, text: text)
            }
            pocketMap[num]?.residueIds.append(f.residueId)
        }

        return pocketMap.map { (num, info) in
            PocketInfo(
                id: num,
                pocketNumber: num,
                meanPLDDT: nil,
                volume: nil,
                druggabilityScore: info.probability,
                residueIds: info.residueIds.sorted()
            )
        }.sorted { $0.druggabilityScore > $1.druggabilityScore }
    }

    // MARK: - Recent searches

    private func saveRecentSearch(gene: String, uniprot: String) {
        recentSearches.removeAll { $0.gene == gene && $0.uniprot == uniprot }
        recentSearches.insert(RecentSearch(gene: gene, uniprot: uniprot), at: 0)
        if recentSearches.count > 5 { recentSearches = Array(recentSearches.prefix(5)) }
        let data = recentSearches.map { "\($0.gene)|\($0.uniprot)" }
        UserDefaults.standard.set(data, forKey: "g2p_recentSearches")
    }

    private func loadRecentSearches() {
        guard let data = UserDefaults.standard.stringArray(forKey: "g2p_recentSearches") else { return }
        recentSearches = data.compactMap {
            let parts = $0.split(separator: "|")
            guard parts.count == 2 else { return nil }
            return RecentSearch(gene: String(parts[0]), uniprot: String(parts[1]))
        }
    }

    // MARK: - Helpers

    func navigateToSequence(highlighting residueIds: [Int]) {
        highlightedResidues = Set(residueIds)
        selectedTab = 1
    }

    func navigateToStructure(highlighting residueIds: [Int] = []) {
        if !residueIds.isEmpty {
            highlightedResidues = Set(residueIds)
        }
        selectedTab = 2
    }

    func clearCache() async {
        await service.clearCache()
        loadedFromCache = false
    }
}

// MARK: - Pocket text parsing helpers

private func extractPocketNumber(from text: String) -> Int? {
    let pattern = #"Pocket\s+(\d+)"#
    guard let regex = try? NSRegularExpression(pattern: pattern),
          let match = regex.firstMatch(in: text, range: NSRange(text.startIndex..., in: text)),
          let range = Range(match.range(at: 1), in: text) else { return nil }
    return Int(text[range])
}

private func extractValue(from text: String, label: String) -> Double? {
    let pattern = "\(label):\\s*([\\d.]+)"
    guard let regex = try? NSRegularExpression(pattern: pattern),
          let match = regex.firstMatch(in: text, range: NSRange(text.startIndex..., in: text)),
          let range = Range(match.range(at: 1), in: text) else { return nil }
    return Double(text[range])
}

struct RecentSearch: Identifiable, Sendable {
    var id: String { "\(gene)|\(uniprot)" }
    let gene: String
    let uniprot: String
}
