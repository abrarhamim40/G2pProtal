//
//  G2pPortalApp.swift
//  G2pPortal
//
//  Created by Abrar Hamim on 22/4/26.
//
import Foundation

actor G2PService {
    private let baseURL = "https://g2p.broadinstitute.org/api"
    private let gnomadURL = "https://storage.googleapis.com/g2p-portal/portal_data/2024_q4_data/gnomad_variants_by_gene_2024-12"
    private let clinvarURL = "https://storage.googleapis.com/g2p-portal/portal_data/2026_04_data/clinvar_variants_by_gene_2026-04"

    private let session: URLSession = {
        let config = URLSessionConfiguration.default
        config.timeoutIntervalForRequest = 60
        config.timeoutIntervalForResource = 120
        config.requestCachePolicy = .returnCacheDataElseLoad
        return URLSession(configuration: config)
    }()

    enum G2PError: LocalizedError {
        case badURL
        case httpError(Int)
        case invalidResponse
        case emptyData

        var errorDescription: String? {
            switch self {
            case .badURL: return "Invalid URL"
            case .httpError(let c): return "Server error \(c) — check gene/UniProt IDs"
            case .invalidResponse: return "Invalid response format"
            case .emptyData: return "API returned empty data"
            }
        }
    }

    /// Fetch raw text for a URL, serving from the persistent cache when available.
    /// On a cache miss the network is hit and the successful payload is stored,
    /// so the same request never goes to the API twice.
    private func fetchText(from urlStr: String) async throws -> String {
        guard let url = URL(string: urlStr) else { throw G2PError.badURL }

        if let cached = await ResponseCache.shared.text(for: urlStr) {
            return cached
        }

        let (data, response) = try await session.data(from: url)
        if let http = response as? HTTPURLResponse, http.statusCode != 200 {
            throw G2PError.httpError(http.statusCode)
        }
        guard let text = String(data: data, encoding: .utf8) else { throw G2PError.invalidResponse }

        await ResponseCache.shared.store(text, for: urlStr)
        return text
    }

    /// True if the core protein-features payload for this search is already cached
    /// (i.e. the next load will not hit the API).
    func isProteinCached(gene: String, uniprot: String) async -> Bool {
        let urlStr = "\(baseURL)/gene/\(gene)/protein/\(uniprot)/protein-features"
        return await ResponseCache.shared.contains(key: urlStr)
    }

    func clearCache() async {
        await ResponseCache.shared.clear()
    }

    func fetchProteinFeatures(gene: String, uniprot: String) async throws -> [ProteinFeature] {
        let urlStr = "\(baseURL)/gene/\(gene)/protein/\(uniprot)/protein-features"
        let text = try await fetchText(from: urlStr)

        let rows = TSVParser.parse(text)
        guard !rows.isEmpty else { throw G2PError.emptyData }
        return rows.map { ProteinFeature(from: $0) }
    }

    func fetchIsoformMapping(gene: String, uniprot: String) async throws -> [IsoformMapping] {
        let urlStr = "\(baseURL)/gene/\(gene)/protein/\(uniprot)/gene-transcript-protein-isoform-structure-map"
        let text = try await fetchText(from: urlStr)

        let rows = TSVParser.parse(text)
        return rows.map { IsoformMapping(from: $0) }
    }

    func fetchIsoformAlignment(gene: String, canonical: String, alternative: String) async throws -> IsoformAlignment {
        async let canonFasta = fetchUniProtFASTA(canonical)
        async let altFasta = fetchUniProtFASTA(alternative)
        let (cFasta, aFasta) = try await (canonFasta, altFasta)

        let cSeq = FastaParser.sequence(from: cFasta)
        let aSeq = FastaParser.sequence(from: aFasta)
        guard !cSeq.isEmpty, !aSeq.isEmpty else { throw G2PError.emptyData }

        let aligned = SequenceAligner.needlemanWunsch(cSeq, aSeq)
        let positions = SequenceAligner.toPositions(
            canonicalAligned: aligned.alignedA,
            alternativeAligned: aligned.alignedB
        )
        return IsoformAlignment(canonicalId: canonical, alternativeId: alternative, positions: positions)
    }

    private func fetchUniProtFASTA(_ isoformId: String) async throws -> String {
        let urlStr = "https://rest.uniprot.org/uniprotkb/\(isoformId).fasta"
        return try await fetchText(from: urlStr)
    }

    func fetchGnomADVariants(gene: String, uniprot: String) async -> [Variant] {
        let urlStr = "\(gnomadURL)/gnomAD_\(gene.uppercased()).tsv"
        do {
            let text = try await fetchText(from: urlStr)
            return Variant.parseGnomAD(text: text, canonicalUniprot: uniprot)
        } catch {
            return []
        }
    }

    func fetchClinVarVariants(gene: String) async -> [Variant] {
        let urlStr = "\(clinvarURL)/clinvar_\(gene.uppercased()).txt"
        do {
            let text = try await fetchText(from: urlStr)
            return Variant.parseClinVar(text: text)
        } catch {
            return []
        }
    }

}
