//
//  G2pPortalApp.swift
//  G2pPortal
//
//  Created by Abrar Hamim on 22/4/26.
//

import Foundation

enum VariantSource: String, Sendable {
    case gnomAD, clinVar
}

enum VariantType: String, Sendable, CaseIterable {
    case missense = "Missense"
    case nonsense = "Nonsense"
    case frameshift = "Frameshift"
    case synonymous = "Synonymous"
    case inFrameIndel = "In-frame Indel"
    case startLost = "Start lost"
    case stopLost = "Stop lost"
    case other = "Other"

    init(raw: String) {
        let normalized = raw.trimmingCharacters(in: .whitespaces)
        self = VariantType(rawValue: normalized) ?? .other
    }
}

enum ClinicalSignificance: String, Sendable {
    case pathogenicLikely = "PLP"   // Pathogenic / Likely pathogenic
    case benignLikely = "BLB"       // Benign / Likely benign
    case uncertain = "VUS"
    case conflicting = "CON"
    case other = "OTH"

    init(category: String) {
        let c = category.uppercased().trimmingCharacters(in: .whitespaces)
        if c.contains("PLP") || c.contains("PATH") { self = .pathogenicLikely }
        else if c.contains("BLB") || c.contains("BENIGN") { self = .benignLikely }
        else if c.contains("VUS") || c.contains("UNCERTAIN") { self = .uncertain }
        else if c.contains("CON") { self = .conflicting }
        else { self = .other }
    }

    var displayName: String {
        switch self {
        case .pathogenicLikely: return "Pathogenic / Likely pathogenic"
        case .benignLikely: return "Benign / Likely benign"
        case .uncertain: return "VUS"
        case .conflicting: return "Conflicting"
        case .other: return "Other"
        }
    }
}

struct Variant: Identifiable, Hashable, Sendable {
    let id: String
    let proteinPosition: Int
    let type: VariantType
    let source: VariantSource
    let proteinConsequence: String?
    let alleleFreq: Double?
    let alleleCount: Double?
    let clinicalSignificance: ClinicalSignificance?
    let clinicalSignificanceRaw: String?
    let phenotypes: String?
    let isoform: String?
}

extension Variant {
    static func parseGnomAD(text: String, canonicalUniprot: String) -> [Variant] {
        let rows = TSVParser.parse(text)
        let canonicalIso = "\(canonicalUniprot)-1"
        var seen = Set<String>()
        var out: [Variant] = []

        for row in rows {
            let isoform = row["UNIPROT_ISOFORM"] ?? ""
            // Canonical only — match either bare uniprot or "-1"
            guard isoform == canonicalUniprot || isoform == canonicalIso else { continue }
            guard let pos = Int(row["Protein_position"] ?? "") else { continue }

            let typeStr = row["Type (protein change)"] ?? ""
            let variantId = row["Variant_ID"] ?? "\(pos)-\(typeStr)"
            let dedupeKey = "\(variantId)-\(pos)"
            if seen.contains(dedupeKey) { continue }
            seen.insert(dedupeKey)

            out.append(Variant(
                id: "gnomad-\(dedupeKey)",
                proteinPosition: pos,
                type: VariantType(raw: typeStr),
                source: .gnomAD,
                proteinConsequence: row["HGVSp"],
                alleleFreq: Double(row["AF"] ?? ""),
                alleleCount: Double(row["AC"] ?? ""),
                clinicalSignificance: nil,
                clinicalSignificanceRaw: nil,
                phenotypes: nil,
                isoform: isoform
            ))
        }
        return out
    }

    static func parseClinVar(text: String) -> [Variant] {
        let rows = TSVParser.parse(text)
        return rows.compactMap { row in
            guard let pos = Int(row["Protein position"] ?? "") else { return nil }
            let typeStr = row["Type (protein change)"] ?? ""
            let variationId = row["Variation ID"] ?? "\(pos)-\(typeStr)"
            let csRaw = row["Clinical Significance"] ?? ""
            let csCategory = row["CS_category"] ?? ""

            return Variant(
                id: "clinvar-\(variationId)",
                proteinPosition: pos,
                type: VariantType(raw: typeStr),
                source: .clinVar,
                proteinConsequence: row["Protein Consequence"],
                alleleFreq: nil,
                alleleCount: nil,
                clinicalSignificance: ClinicalSignificance(category: csCategory),
                clinicalSignificanceRaw: csRaw,
                phenotypes: row["Phenotypes"],
                isoform: nil
            )
        }
    }
}
