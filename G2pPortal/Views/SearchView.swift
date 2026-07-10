//
//  G2pPortalApp.swift
//  G2pPortal
//
//  Created by Abrar Hamim on 22/4/26.
//

import SwiftUI

struct SearchView: View {
    @Bindable var viewModel: ProteinViewModel
    @State private var geneInput = "LDLR"
    @State private var uniprotInput = "P01130"
    @State private var showAdditionalResources = false

    var body: some View {
        NavigationStack {
            ScrollView {
                VStack(spacing: 24) {
                    headerSection
                    if !viewModel.features.isEmpty {
                        proteinInfoCard
                    }
                    inputSection
                    presetsSection
                    recentSection
                    offlineSection
                    clearCacheButton
                }
                .padding(16)
            }
            .background(Color.g2pBg)
            .navigationTitle("G2P Explorer")
            .sheet(isPresented: $showAdditionalResources) {
                AdditionalResourcesSheet(gene: viewModel.geneName, uniprot: viewModel.uniprotId)
                    .presentationDetents([.medium, .large])
            }
        }
    }

    private var proteinInfoCard: some View {
        VStack(alignment: .leading, spacing: 12) {
            HStack(alignment: .firstTextBaseline) {
                Text(viewModel.geneName)
                    .font(.system(.title, design: .monospaced, weight: .bold))
                    .foregroundStyle(.white)
                Text(viewModel.uniprotId)
                    .font(.system(.subheadline, design: .monospaced))
                    .foregroundStyle(Color.g2pAccent)
                Spacer()
                if viewModel.loadedFromCache {
                    HStack(spacing: 3) {
                        Image(systemName: "bolt.fill")
                        Text("Cached")
                    }
                    .font(.system(size: 10, weight: .semibold))
                    .foregroundStyle(Color.g2pSuccess)
                    .padding(.horizontal, 6)
                    .padding(.vertical, 2)
                    .background(Color.g2pSuccess.opacity(0.15))
                    .clipShape(Capsule())
                }
                Text("\(viewModel.features.count) residues")
                    .font(.caption2)
                    .foregroundStyle(Color.g2pTextMuted)
            }

            Text("External links")
                .font(.caption2)
                .foregroundStyle(Color.g2pTextMuted)

            LazyVGrid(columns: [GridItem(.adaptive(minimum: 100), spacing: 6)], spacing: 6) {
                externalLink("UniProt", "https://www.uniprot.org/uniprotkb/\(viewModel.uniprotId)/entry")
                externalLink("AlphaFold", "https://alphafold.ebi.ac.uk/entry/\(viewModel.uniprotId)")
                externalLink("GeneCards", "https://www.genecards.org/cgi-bin/carddisp.pl?gene=\(viewModel.geneName)")
                externalLink("HGNC", "https://www.genenames.org/tools/search/#!/?query=\(viewModel.geneName)")
                externalLink("Ensembl", "https://www.ensembl.org/Homo_sapiens/Gene/Summary?g=\(viewModel.geneName)")
                externalLink("RCSB PDB", "https://www.rcsb.org/uniprot/\(viewModel.uniprotId)")
            }

            Button {
                showAdditionalResources = true
            } label: {
                HStack {
                    Image(systemName: "link")
                    Text("More Resources (UCSC, ChEMBL, OMIM…)")
                        .font(.caption)
                    Spacer()
                    Image(systemName: "chevron.right").font(.caption2)
                }
                .foregroundStyle(Color.g2pAccent)
                .padding(10)
                .background(Color.g2pAccent.opacity(0.1))
                .clipShape(RoundedRectangle(cornerRadius: 8))
            }
        }
        .padding(16)
        .background(Color.g2pCard)
        .clipShape(RoundedRectangle(cornerRadius: 12))
    }

    private func externalLink(_ label: String, _ url: String) -> some View {
        Link(destination: URL(string: url)!) {
            HStack(spacing: 4) {
                Text(label)
                    .font(.caption.weight(.medium))
                Image(systemName: "arrow.up.right.square")
                    .font(.caption2)
            }
            .padding(.horizontal, 10)
            .padding(.vertical, 6)
            .background(Color.g2pAccent.opacity(0.15))
            .foregroundStyle(Color.g2pAccent)
            .clipShape(Capsule())
        }
    }

    private var headerSection: some View {
        VStack(spacing: 8) {
            Image(systemName: "atom")
                .font(.system(size: 56))
                .foregroundStyle(
                    LinearGradient(colors: [.g2pAccent, .g2pPurple], startPoint: .topLeading, endPoint: .bottomTrailing)
                )
            Text("Genomics 2 Proteins")
                .font(.title3)
                .foregroundStyle(Color.g2pTextMuted)
        }
        .padding(.top, 8)
    }

    private var inputSection: some View {
        VStack(spacing: 12) {
            HStack(spacing: 12) {
                VStack(alignment: .leading, spacing: 4) {
                    Text("Gene Name")
                        .font(.caption)
                        .foregroundStyle(Color.g2pTextMuted)
                    TextField("e.g. LDLR", text: $geneInput)
                        .textFieldStyle(.roundedBorder)
                        .font(.system(.body, design: .monospaced))
                        .autocorrectionDisabled()
                        .textInputAutocapitalization(.characters)
                }
                VStack(alignment: .leading, spacing: 4) {
                    Text("UniProt ID")
                        .font(.caption)
                        .foregroundStyle(Color.g2pTextMuted)
                    TextField("e.g. P01130", text: $uniprotInput)
                        .textFieldStyle(.roundedBorder)
                        .font(.system(.body, design: .monospaced))
                        .autocorrectionDisabled()
                        .textInputAutocapitalization(.characters)
                }
            }

            Button {
                UIImpactFeedbackGenerator(style: .light).impactOccurred()
                Task { await viewModel.loadProtein(gene: geneInput, uniprot: uniprotInput) }
            } label: {
                HStack {
                    Image(systemName: "magnifyingglass")
                    Text("Load Protein Data")
                        .fontWeight(.semibold)
                }
                .frame(maxWidth: .infinity)
                .padding(.vertical, 14)
                .background(Color.g2pAccent)
                .foregroundStyle(.white)
                .clipShape(RoundedRectangle(cornerRadius: 12))
            }
            .disabled(geneInput.isEmpty || uniprotInput.isEmpty)

            if viewModel.isLoading {
                ProgressView()
                    .tint(.g2pAccent)
            }

            if let error = viewModel.errorMessage {
                Text(error)
                    .font(.caption)
                    .foregroundStyle(Color.g2pDanger)
                    .padding(12)
                    .frame(maxWidth: .infinity, alignment: .leading)
                    .background(Color.g2pDanger.opacity(0.1))
                    .clipShape(RoundedRectangle(cornerRadius: 8))
            }
        }
    }

    private var presetsSection: some View {
        VStack(alignment: .leading, spacing: 12) {
            Text("Quick Presets")
                .font(.headline)
                .foregroundStyle(.white)

            LazyVGrid(columns: [GridItem(.flexible()), GridItem(.flexible())], spacing: 8) {
                ForEach(GenePreset.presets) { preset in
                    Button {
                        UIImpactFeedbackGenerator(style: .light).impactOccurred()
                        geneInput = preset.gene
                        uniprotInput = preset.uniprot
                        Task { await viewModel.loadProtein(gene: preset.gene, uniprot: preset.uniprot) }
                    } label: {
                        VStack(alignment: .leading, spacing: 4) {
                            HStack {
                                Text(preset.gene)
                                    .font(.system(.subheadline, design: .monospaced, weight: .bold))
                                    .foregroundStyle(.white)
                                Spacer()
                                Text(preset.uniprot)
                                    .font(.system(.caption2, design: .monospaced))
                                    .foregroundStyle(Color.g2pAccent)
                            }
                            Text(preset.description)
                                .font(.caption2)
                                .foregroundStyle(Color.g2pTextMuted)
                                .lineLimit(1)
                        }
                        .padding(12)
                        .background(Color.g2pCard)
                        .clipShape(RoundedRectangle(cornerRadius: 10))
                    }
                }
            }
        }
    }

    @ViewBuilder
    private var recentSection: some View {
        if !viewModel.recentSearches.isEmpty {
            VStack(alignment: .leading, spacing: 12) {
                Text("Recent Searches")
                    .font(.headline)
                    .foregroundStyle(.white)

                ForEach(viewModel.recentSearches) { search in
                    Button {
                        geneInput = search.gene
                        uniprotInput = search.uniprot
                        Task { await viewModel.loadProtein(gene: search.gene, uniprot: search.uniprot) }
                    } label: {
                        HStack {
                            Image(systemName: "clock")
                                .foregroundStyle(Color.g2pTextMuted)
                            Text(search.gene)
                                .font(.system(.body, design: .monospaced, weight: .medium))
                                .foregroundStyle(.white)
                            Text(search.uniprot)
                                .font(.system(.caption, design: .monospaced))
                                .foregroundStyle(Color.g2pAccent)
                            Spacer()
                            Image(systemName: "chevron.right")
                                .font(.caption)
                                .foregroundStyle(Color.g2pTextMuted)
                        }
                        .padding(12)
                        .background(Color.g2pCard)
                        .clipShape(RoundedRectangle(cornerRadius: 8))
                    }
                }
            }
        }
    }

    private var clearCacheButton: some View {
        Button {
            Task { await viewModel.clearCache() }
        } label: {
            HStack(spacing: 4) {
                Image(systemName: "trash")
                Text("Clear cached data")
            }
            .font(.caption)
            .foregroundStyle(Color.g2pTextMuted)
        }
        .padding(.top, 4)
    }

    private var offlineSection: some View {
        Button {
            UIImpactFeedbackGenerator(style: .medium).impactOccurred()
            geneInput = "LDLR"
            uniprotInput = "P01130"
            Task { await viewModel.loadOfflineSample() }
        } label: {
            HStack {
                Image(systemName: "internaldrive")
                Text("Load Offline Sample (LDLR)")
                    .fontWeight(.medium)
            }
            .frame(maxWidth: .infinity)
            .padding(.vertical, 14)
            .background(Color.g2pElevated)
            .foregroundStyle(Color.g2pTextMuted)
            .clipShape(RoundedRectangle(cornerRadius: 12))
            .overlay(
                RoundedRectangle(cornerRadius: 12)
                    .stroke(Color.g2pTextMuted.opacity(0.3), lineWidth: 1)
            )
        }
    }
}

// MARK: - Additional Resources Sheet

private struct AdditionalResourcesSheet: View {
    let gene: String
    let uniprot: String
    @Environment(\.dismiss) private var dismiss

    var body: some View {
        NavigationStack {
            List {
                Section("Gene Annotations") {
                    resourceRow("UCSC Genome Browser", "https://genome.ucsc.edu/cgi-bin/hgGene?hgg_gene=\(gene)")
                    resourceRow("NCBI Gene", "https://www.ncbi.nlm.nih.gov/gene/?term=\(gene)")
                    resourceRow("Ensembl", "https://www.ensembl.org/Homo_sapiens/Gene/Summary?g=\(gene)")
                }

                Section("Protein") {
                    resourceRow("UniProt entry", "https://www.uniprot.org/uniprotkb/\(uniprot)/entry")
                    resourceRow("AlphaFold", "https://alphafold.ebi.ac.uk/entry/\(uniprot)")
                    resourceRow("InterPro", "https://www.ebi.ac.uk/interpro/protein/UniProt/\(uniprot)/")
                    resourceRow("RCSB PDB", "https://www.rcsb.org/uniprot/\(uniprot)")
                    resourceRow("STRING (interactions)", "https://string-db.org/cgi/network?identifiers=\(uniprot)")
                }

                Section("Chemical Interactions") {
                    resourceRow("ChEMBL", "https://www.ebi.ac.uk/chembl/g/#search_results/all/query=\(gene)")
                    resourceRow("DrugBank", "https://go.drugbank.com/unearth/q?searcher=drugs&query=\(gene)")
                    resourceRow("Open Targets", "https://platform.opentargets.org/search?q=\(gene)")
                }

                Section("Disease Annotations") {
                    resourceRow("OMIM", "https://www.omim.org/search/?search=\(gene)")
                    resourceRow("Orphanet", "https://www.orpha.net/en/disease/search?diseaseGroup=\(gene)")
                    resourceRow("DisGeNET", "https://www.disgenet.org/search?view=GENES&q=\(gene)")
                    resourceRow("ClinVar", "https://www.ncbi.nlm.nih.gov/clinvar/?term=\(gene)%5Bgene%5D")
                }

                Section("Variants") {
                    resourceRow("gnomAD", "https://gnomad.broadinstitute.org/gene/\(gene)")
                    resourceRow("dbSNP", "https://www.ncbi.nlm.nih.gov/snp/?term=\(gene)")
                }
            }
            .listStyle(.insetGrouped)
            .scrollContentBackground(.hidden)
            .background(Color.g2pBg)
            .navigationTitle("\(gene) Resources")
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .topBarTrailing) {
                    Button("Done") { dismiss() }
                }
            }
        }
    }

    private func resourceRow(_ label: String, _ url: String) -> some View {
        Link(destination: URL(string: url)!) {
            HStack {
                Text(label)
                    .foregroundStyle(.white)
                Spacer()
                Image(systemName: "arrow.up.right.square")
                    .foregroundStyle(Color.g2pAccent)
            }
        }
    }
}
