//
//  G2pPortalApp.swift
//  G2pPortal
//
//  Created by Abrar Hamim on 22/4/26.
//

//
//  G2pPortalApp.swift
//  G2pPortal
//
//  Created by Abrar Hamim on 22/4/26.
//

import Foundation

struct AlignmentPosition: Identifiable, Hashable, Sendable {
    let id: Int
    let residueId: Int
    let aminoAcid: String
    let alignedResidueId: Int?
    let alignedAminoAcid: String?

    var isGap: Bool { alignedResidueId == nil }
}

struct IsoformAlignment: Sendable {
    let canonicalId: String
    let alternativeId: String
    let positions: [AlignmentPosition]

    var gapCount: Int { positions.filter { $0.isGap }.count }

    var gapRanges: [ClosedRange<Int>] {
        var ranges: [ClosedRange<Int>] = []
        var start: Int?
        for p in positions {
            if p.isGap {
                if start == nil { start = p.residueId }
            } else {
                if let s = start {
                    ranges.append(s...(p.residueId - 1))
                }
                start = nil
            }
        }
        if let s = start, let last = positions.last {
            ranges.append(s...last.residueId)
        }
        return ranges
    }
}
