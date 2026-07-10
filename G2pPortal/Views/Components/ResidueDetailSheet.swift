//
//  G2pPortalApp.swift
//  G2pPortal
//
//  Created by Abrar Hamim on 22/4/26.
//

import SwiftUI

struct ResidueDetailSheet: View {
    let feature: ProteinFeature

    var body: some View {
        NavigationStack {
            ScrollView {
                VStack(alignment: .leading, spacing: 20) {
                    headerSection
                    structureSection
                    annotationSection
                    ptmSection
                    pocketSection
                    interactionSection
                    rawDataSection
                }
                .padding(16)
            }
            .background(Color.g2pBg)
            .navigationTitle("Residue \(feature.residueId)")
            .navigationBarTitleDisplayMode(.inline)
        }
    }

    private var headerSection: some View {
        VStack(alignment: .leading, spacing: 8) {
            HStack(spacing: 16) {
                Text(feature.aminoAcid)
                    .font(.system(size: 48, weight: .bold, design: .monospaced))
                    .foregroundStyle(Color.g2pAccent)

                VStack(alignment: .leading, spacing: 4) {
                    Text(feature.aminoAcidName ?? "")
                        .font(.title3.bold())
                        .foregroundStyle(.white)
                    Text("Position \(feature.residueId)")
                        .font(.system(.body, design: .monospaced))
                        .foregroundStyle(Color.g2pTextMuted)
                    if let props = feature.aminoAcidProperties {
                        Text(props)
                            .font(.caption)
                            .foregroundStyle(Color.g2pTextMuted)
                    }
                }
            }
        }
        .padding(16)
        .frame(maxWidth: .infinity, alignment: .leading)
        .background(Color.g2pCard)
        .clipShape(RoundedRectangle(cornerRadius: 12))
    }

    private var structureSection: some View {
        sectionCard(title: "Structure") {
            detailRow("pLDDT", feature.pLDDT.map { String(format: "%.1f", $0) },
                       color: Color.pLDDTColor(feature.pLDDT))
            detailRow("ASA", feature.accessibleSurfaceArea.map { String(format: "%.1f \u{00C5}\u{00B2}", $0) })
            detailRow("Phi", feature.phiAngle.map { String(format: "%.1f\u{00B0}", $0) })
            detailRow("Psi", feature.psiAngle.map { String(format: "%.1f\u{00B0}", $0) })
            detailRow("SS (3-state)", feature.secondaryStructure3)
            detailRow("SS (9-state)", feature.secondaryStructure9)
            detailRow("Molar mass", feature.molarMass.map { String(format: "%.0f g/mol", $0) })
            detailRow("Hydropathy", feature.hydropathy.map { String(format: "%.1f", $0) })
        }
    }

    private var annotationSection: some View {
        sectionCard(title: "UniProt Annotations") {
            detailRow("Domain", feature.domain, color: .g2pAccent)
            detailRow("Repeat", feature.repeatFeature, color: .g2pPurple)
            detailRow("Region", feature.region)
            detailRow("Topological", feature.topologicalDomain, color: .g2pCyan)
            detailRow("Signal", feature.signal, color: .g2pWarning)
            detailRow("Transmembrane", feature.transmembrane, color: .g2pDanger)
            detailRow("Chain", feature.chain)
            detailRow("Active site", feature.activeSite, color: .g2pDanger)
            detailRow("Binding site", feature.bindingSite, color: .g2pPurple)
            detailRow("Disulfide", feature.disulfideBond, color: .g2pOrange)
            detailRow("Glycosylation", feature.glycosylation)
            if let muta = feature.mutagenesis {
                VStack(alignment: .leading, spacing: 4) {
                    Text("Mutagenesis")
                        .font(.caption)
                        .foregroundStyle(Color.g2pWarning)
                    Text(muta)
                        .font(.caption2)
                        .foregroundStyle(.white)
                }
                .padding(.vertical, 4)
            }
        }
    }

    private var ptmSection: some View {
        sectionCard(title: "Post-Translational Modifications") {
            detailRow("Phosphorylation", feature.phosphorylation, color: .g2pSuccess)
            detailRow("Ubiquitination", feature.ubiquitination)
            detailRow("Acetylation", feature.acetylation)
            detailRow("Methylation", feature.methylation)
            detailRow("O-GalNAc", feature.oGalNAc)
            detailRow("O-GlcNAc", feature.oGlcNAc)
            detailRow("SUMOylation", feature.sumoylation)
            detailRow("SNP-associated", feature.snpAssociatedPTMs, color: .g2pDanger)
            detailRow("Disease PTMs", feature.diseaseAssociatedPTMs, color: .g2pDanger)
        }
    }

    private var pocketSection: some View {
        sectionCard(title: "Druggable Pockets") {
            detailRow("fpocket", feature.fpocketNumber)
            detailRow("fpocket score", feature.fpocketDruggability.map { String(format: "%.4f", $0) })
            detailRow("p2rank", feature.p2rankNumber)
            detailRow("p2rank prob", feature.p2rankProbability.map { String(format: "%.4f", $0) })
        }
    }

    private var interactionSection: some View {
        sectionCard(title: "Interactions") {
            detailRow("H-bond (PDB)", feature.intraHBondPDB)
            detailRow("H-bond (AF2)", feature.intraHBondAF)
            detailRow("Non-bonded (PDB)", feature.intraNonBondPDB)
            detailRow("Non-bonded (AF2)", feature.intraNonBondAF)
            detailRow("Disulfide (PDB)", feature.intraDisulfidePDB)
            detailRow("Disulfide (AF2)", feature.intraDisulfideAF)
            detailRow("Salt bridge (PDB)", feature.intraSaltPDB)
            detailRow("Salt bridge (AF2)", feature.intraSaltAF)
            detailRow("Inter H-bond", feature.interHBondPDB)
            detailRow("Inter non-bonded", feature.interNonBondPDB)
            detailRow("Inter disulfide", feature.interDisulfidePDB)
            detailRow("Inter salt bridge", feature.interSaltPDB)
        }
    }

    private var rawDataSection: some View {
        sectionCard(title: "All Columns (\(feature.rawColumns.count))") {
            ForEach(feature.rawColumns.sorted(by: { $0.key < $1.key }), id: \.key) { key, value in
                if !value.isEmpty {
                    VStack(alignment: .leading, spacing: 2) {
                        Text(key)
                            .font(.caption2)
                            .foregroundStyle(Color.g2pTextMuted)
                        Text(value)
                            .font(.caption)
                            .foregroundStyle(.white)
                    }
                    .padding(.vertical, 2)
                }
            }
        }
    }

    private func sectionCard(title: String, @ViewBuilder content: () -> some View) -> some View {
        VStack(alignment: .leading, spacing: 8) {
            Text(title)
                .font(.headline)
                .foregroundStyle(.white)
            content()
        }
        .padding(16)
        .frame(maxWidth: .infinity, alignment: .leading)
        .background(Color.g2pCard)
        .clipShape(RoundedRectangle(cornerRadius: 12))
    }

    @ViewBuilder
    private func detailRow(_ label: String, _ value: String?, color: Color = .white) -> some View {
        if let value, !value.isEmpty {
            HStack(alignment: .top) {
                Text(label)
                    .font(.caption)
                    .foregroundStyle(Color.g2pTextMuted)
                    .frame(width: 120, alignment: .leading)
                Text(value)
                    .font(.system(.caption, design: .monospaced))
                    .foregroundStyle(color)
                    .frame(maxWidth: .infinity, alignment: .leading)
            }
            .padding(.vertical, 2)
        }
    }
}
