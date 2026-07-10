//
//  G2pPortalApp.swift
//  G2pPortal
//
//  Created by Abrar Hamim on 22/4/26.
//

import Foundation

struct GenePreset: Identifiable, Sendable {
    let id: String
    let gene: String
    let uniprot: String
    let description: String

    static let presets: [GenePreset] = [
        GenePreset(id: "BRCA1", gene: "BRCA1", uniprot: "P38398", description: "Breast cancer (paper default)"),
        GenePreset(id: "TP53", gene: "TP53", uniprot: "P04637", description: "Guardian of genome"),
        GenePreset(id: "LDLR", gene: "LDLR", uniprot: "P01130", description: "Familial hypercholesterolemia"),
        GenePreset(id: "MORC2", gene: "MORC2", uniprot: "Q9Y6X9", description: "Paper Case 1: CMT disease"),
        GenePreset(id: "DNMT3A", gene: "DNMT3A", uniprot: "Q9Y6K1", description: "Paper Case 2: Leukemia"),
        GenePreset(id: "EGFR", gene: "EGFR", uniprot: "P00533", description: "Lung cancer target"),
        GenePreset(id: "KRAS", gene: "KRAS", uniprot: "P01116", description: "Famous oncogene"),
        GenePreset(id: "BRCA2", gene: "BRCA2", uniprot: "P51587", description: "Breast cancer"),
    ]
}
