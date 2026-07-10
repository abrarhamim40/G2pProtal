//
//  G2pPortalApp.swift
//  G2pPortal
//
//  Created by Abrar Hamim on 22/4/26.
//

import Foundation

struct ProteinFeature: Identifiable, Sendable {
    let id: Int
    let residueId: Int
    let aminoAcid: String
    let aminoAcidName: String?
    let aminoAcidProperties: String?

    // Structure
    let pLDDT: Double?
    let accessibleSurfaceArea: Double?
    let phiAngle: Double?
    let psiAngle: Double?
    let secondaryStructure3: String?
    let secondaryStructure9: String?
    let secondaryStructurePDBe: String?

    // UniProt annotations
    let domain: String?
    let repeatFeature: String?
    let topologicalDomain: String?
    let signal: String?
    let transmembrane: String?
    let chain: String?
    let activeSite: String?
    let bindingSite: String?
    let disulfideBond: String?
    let glycosylation: String?
    let motif: String?
    let mutagenesis: String?
    let region: String?

    // Physicochemical
    let molarMass: Double?
    let hydropathy: Double?

    // PTMs
    let phosphorylation: String?
    let ubiquitination: String?
    let acetylation: String?
    let methylation: String?
    let oGalNAc: String?
    let oGlcNAc: String?
    let sumoylation: String?
    let snpAssociatedPTMs: String?
    let diseaseAssociatedPTMs: String?

    // Druggable pockets
    let fpocketNumber: String?
    let fpocketDruggability: Double?
    let p2rankNumber: String?
    let p2rankProbability: Double?

    // Interactions
    let intraHBondPDB: String?
    let intraHBondAF: String?
    let intraNonBondPDB: String?
    let intraNonBondAF: String?
    let intraDisulfidePDB: String?
    let intraDisulfideAF: String?
    let intraSaltPDB: String?
    let intraSaltAF: String?
    let interHBondPDB: String?
    let interNonBondPDB: String?
    let interDisulfidePDB: String?
    let interSaltPDB: String?

    // Raw data for detail view
    let rawColumns: [String: String]

    init(from row: [String: String]) {
        let resId = Int(row["residueId"] ?? "") ?? 0
        self.id = resId
        self.residueId = resId
        self.aminoAcid = row["AA"] ?? ""
        self.aminoAcidName = TSVParser.optionalString(row, "Amino acid residues")
        self.aminoAcidProperties = TSVParser.optionalString(row, "Amino acid properties")

        self.pLDDT = TSVParser.optionalDouble(row, "AlphaFold confidence (pLDDT)")
        self.accessibleSurfaceArea = TSVParser.optionalDouble(row, "Accessible surface area (\u{00C5}\u{00B2})*")
        self.phiAngle = TSVParser.optionalDouble(row, "Phi angle (degrees)*")
        self.psiAngle = TSVParser.optionalDouble(row, "Psi angle (degrees)*")
        self.secondaryStructure3 = TSVParser.optionalString(row, "Secondary structure (DSSP 3-state)*")
        self.secondaryStructure9 = TSVParser.optionalString(row, "Secondary structure (DSSP 9-state)*")
        self.secondaryStructurePDBe = TSVParser.optionalString(row, "Secondary structure (PDBe/SIFTS)")

        self.domain = TSVParser.optionalString(row, "Domain (UniProt)")
        self.repeatFeature = TSVParser.optionalString(row, "Repeat (UniProt)")
        self.topologicalDomain = TSVParser.optionalString(row, "Topological domain (UniProt)")
        self.signal = TSVParser.optionalString(row, "Signal (UniProt)")
        self.transmembrane = TSVParser.optionalString(row, "Transmembrane (UniProt)")
        self.chain = TSVParser.optionalString(row, "Chain (UniProt)")
        self.activeSite = TSVParser.optionalString(row, "Active site (UniProt)")
        self.bindingSite = TSVParser.optionalString(row, "Binding site (UniProt)")
        self.disulfideBond = TSVParser.optionalString(row, "Disulfide bond (UniProt)")
        self.glycosylation = TSVParser.optionalString(row, "Glycosylation (UniProt)")
        self.motif = TSVParser.optionalString(row, "Motif (UniProt)")
        self.mutagenesis = TSVParser.optionalString(row, "Mutagenesis (UniProt)")
        self.region = TSVParser.optionalString(row, "Region (UniProt)")

        self.molarMass = TSVParser.optionalDouble(row, "Molar mass (g/mol)")
        self.hydropathy = TSVParser.optionalDouble(row, "Hydropathy")

        self.phosphorylation = TSVParser.optionalString(row, "Phosphorylation")
        self.ubiquitination = TSVParser.optionalString(row, "Ubiquitination")
        self.acetylation = TSVParser.optionalString(row, "Acetylation")
        self.methylation = TSVParser.optionalString(row, "Methylation")
        self.oGalNAc = TSVParser.optionalString(row, "O-GalNAc")
        self.oGlcNAc = TSVParser.optionalString(row, "O-GlcNAc")
        self.sumoylation = TSVParser.optionalString(row, "SUMOylation")
        self.snpAssociatedPTMs = TSVParser.optionalString(row, "SNP-associated PTMs")
        self.diseaseAssociatedPTMs = TSVParser.optionalString(row, "Disease-associated PTMs")

        self.fpocketNumber = TSVParser.optionalString(row, "fpocket: pocket number*")
        self.fpocketDruggability = TSVParser.optionalDouble(row, "fpocket: druggability score*")
        self.p2rankNumber = TSVParser.optionalString(row, "p2rank: pocket number*")
        self.p2rankProbability = TSVParser.optionalDouble(row, "p2rank: pocket probability*")

        self.intraHBondPDB = TSVParser.optionalString(row, "Intra-chain Hydrogen bond (PDB)")
        self.intraHBondAF = TSVParser.optionalString(row, "Intra-chain Hydrogen bond (AlphaFold2)")
        self.intraNonBondPDB = TSVParser.optionalString(row, "Intra-chain Non-bonded interaction (PDB)")
        self.intraNonBondAF = TSVParser.optionalString(row, "Intra-chain Non-bonded interaction (AlphaFold2)")
        self.intraDisulfidePDB = TSVParser.optionalString(row, "Intra-chain Disulfide bond (PDB)")
        self.intraDisulfideAF = TSVParser.optionalString(row, "Intra-chain Disulfide bond (AlphaFold2)")
        self.intraSaltPDB = TSVParser.optionalString(row, "Intra-chain Salt bridge (PDB)")
        self.intraSaltAF = TSVParser.optionalString(row, "Intra-chain Salt bridge (AlphaFold2)")
        self.interHBondPDB = TSVParser.optionalString(row, "Inter-chain Hydrogen bond (PDB)")
        self.interNonBondPDB = TSVParser.optionalString(row, "Inter-chain Non-bonded interaction (PDB)")
        self.interDisulfidePDB = TSVParser.optionalString(row, "Inter-chain Disulfide bond (PDB)")
        self.interSaltPDB = TSVParser.optionalString(row, "Inter-chain Salt bridge (PDB)")

        self.rawColumns = row
    }

    var disulfidePartner: Int? {
        guard let text = disulfideBond else { return nil }
        let pattern = #"(\d+)-(\d+)"#
        guard let regex = try? NSRegularExpression(pattern: pattern),
              let match = regex.firstMatch(in: text, range: NSRange(text.startIndex..., in: text)),
              let a = Range(match.range(at: 1), in: text),
              let b = Range(match.range(at: 2), in: text),
              let ra = Int(text[a]), let rb = Int(text[b]) else { return nil }
        return ra == residueId ? rb : ra
    }

    var ssLetter: Character? {
        secondaryStructure3?.first
    }

    var hasPTM: Bool {
        phosphorylation != nil || ubiquitination != nil || acetylation != nil ||
        methylation != nil || oGalNAc != nil || oGlcNAc != nil || sumoylation != nil
    }

    var hasFunctionalSite: Bool {
        activeSite != nil || bindingSite != nil || hasPTM || mutagenesis != nil
    }

    // Domain track: only specific domain/repeat annotations (NOT topological which covers everything)
    var domainAnnotation: String? {
        domain ?? repeatFeature
    }

    var domainSource: String? {
        if domain != nil { return "domain" }
        if repeatFeature != nil { return "repeat" }
        return nil
    }

    // Amino acid property category for coloring
    var aaPropertyCategory: String? {
        guard let props = aminoAcidProperties else { return nil }
        let p = props.lowercased()
        if p.contains("aliphatic") { return "aliphatic" }
        if p.contains("aromatic") { return "aromatic" }
        if p.contains("positive") || p.contains("basic") { return "positive" }
        if p.contains("negative") || p.contains("acidic") { return "negative" }
        if p.contains("polar") || p.contains("hydroxyl") || p.contains("amide") { return "polar" }
        if p.contains("sulfur") || p.contains("thiol") { return "sulfur" }
        if p.contains("special") || p.contains("proline") || p.contains("glycine") { return "special" }
        return "other"
    }
}

extension ProteinFeature: Hashable {
    static func == (lhs: ProteinFeature, rhs: ProteinFeature) -> Bool {
        lhs.residueId == rhs.residueId
    }

    func hash(into hasher: inout Hasher) {
        hasher.combine(residueId)
    }
}
