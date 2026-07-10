
//
//  G2pPortalApp.swift
//  G2pPortal
//
//  Created by Abrar Hamim on 22/4/26.
//

import Foundation

struct IsoformMapping: Identifiable, Hashable, Sendable {
    let id: String
    let uniprotKB: String
    let isoform: String
    let ensemblGeneId: String
    let ensemblProteinId: String
    let ensemblTranscriptId: String
    let refseqMRNAId: String
    let pdbIds: [String]

    var isCanonical: Bool { isoform.contains("(*)") }
    var cleanIsoformId: String { isoform.replacingOccurrences(of: "(*)", with: "").trimmingCharacters(in: .whitespaces) }
    var isCanonicalTranscript: Bool { ensemblTranscriptId.contains("(*)") }
    var isMANETranscript: Bool { refseqMRNAId.contains("(MANE)") }

    init(from row: [String: String]) {
        self.uniprotKB = row["UniProtKB"] ?? ""
        self.isoform = row["UniProt Isoform"] ?? ""
        self.id = self.isoform
        self.ensemblGeneId = row["Ensembl Gene Id"] ?? ""
        self.ensemblProteinId = row["Ensembl Protein Id"] ?? ""
        self.ensemblTranscriptId = row["Ensembl Transcript Id"] ?? ""
        self.refseqMRNAId = row["RefSeq mRNA Id"] ?? ""
        let pdbString = row["PDB Ids"] ?? ""
        self.pdbIds = pdbString.isEmpty ? [] : pdbString
            .components(separatedBy: ",")
            .map { $0.trimmingCharacters(in: .whitespaces) }
            .filter { !$0.isEmpty }
    }
}
