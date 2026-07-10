//
//  G2pPortalApp.swift
//  G2pPortal
//
//  Created by Abrar Hamim on 22/4/26.
//

import Foundation

enum SequenceAligner {
    /// Global pairwise alignment via Needleman-Wunsch.
    /// Returns aligned strings of equal length where '-' marks a gap.
    static func needlemanWunsch(
        _ a: String,
        _ b: String,
        match: Int = 2,
        mismatch: Int = -1,
        gap: Int = -2
    ) -> (alignedA: String, alignedB: String) {
        let aChars = Array(a)
        let bChars = Array(b)
        let m = aChars.count
        let n = bChars.count
        if m == 0 { return (String(repeating: "-", count: n), b) }
        if n == 0 { return (a, String(repeating: "-", count: m)) }

        var dp = [[Int]](repeating: [Int](repeating: 0, count: n + 1), count: m + 1)
        for i in 0...m { dp[i][0] = i * gap }
        for j in 0...n { dp[0][j] = j * gap }

        for i in 1...m {
            for j in 1...n {
                let s = aChars[i - 1] == bChars[j - 1] ? match : mismatch
                let diag = dp[i - 1][j - 1] + s
                let up = dp[i - 1][j] + gap
                let left = dp[i][j - 1] + gap
                dp[i][j] = max(diag, up, left)
            }
        }

        var i = m, j = n
        var alignedA: [Character] = []
        var alignedB: [Character] = []
        alignedA.reserveCapacity(m + n)
        alignedB.reserveCapacity(m + n)

        while i > 0 || j > 0 {
            if i > 0 && j > 0 {
                let s = aChars[i - 1] == bChars[j - 1] ? match : mismatch
                if dp[i][j] == dp[i - 1][j - 1] + s {
                    alignedA.append(aChars[i - 1])
                    alignedB.append(bChars[j - 1])
                    i -= 1; j -= 1
                    continue
                }
            }
            if i > 0 && dp[i][j] == dp[i - 1][j] + gap {
                alignedA.append(aChars[i - 1])
                alignedB.append("-")
                i -= 1
            } else {
                alignedA.append("-")
                alignedB.append(bChars[j - 1])
                j -= 1
            }
        }

        return (String(alignedA.reversed()), String(alignedB.reversed()))
    }

    /// Convert two aligned strings into AlignmentPosition entries indexed
    /// by canonical position (gaps in canonical are skipped).
    static func toPositions(canonicalAligned: String, alternativeAligned: String) -> [AlignmentPosition] {
        let aChars = Array(canonicalAligned)
        let bChars = Array(alternativeAligned)
        precondition(aChars.count == bChars.count, "Aligned sequences must be same length")

        var positions: [AlignmentPosition] = []
        var canonPos = 0
        var altPos = 0
        positions.reserveCapacity(aChars.count)

        for idx in aChars.indices {
            let a = aChars[idx]
            let b = bChars[idx]
            let aIsGap = a == "-"
            let bIsGap = b == "-"

            if !aIsGap { canonPos += 1 }
            if !bIsGap { altPos += 1 }

            // Skip pure-canonical-gap rows — they'd shift indexing of canonical.
            // Insertions in alternative show up as having no canonical residue but
            // the IsoformAlignment model expects canonical-as-anchor, so we drop them.
            if aIsGap { continue }

            positions.append(AlignmentPosition(
                id: canonPos,
                residueId: canonPos,
                aminoAcid: String(a),
                alignedResidueId: bIsGap ? nil : altPos,
                alignedAminoAcid: bIsGap ? nil : String(b)
            ))
        }
        return positions
    }
}

enum FastaParser {
    /// Strip the FASTA header and join sequence lines.
    static func sequence(from fasta: String) -> String {
        let lines = fasta.split(whereSeparator: \.isNewline)
        return lines.dropFirst()
            .joined()
            .replacingOccurrences(of: " ", with: "")
            .replacingOccurrences(of: "\t", with: "")
    }
}
