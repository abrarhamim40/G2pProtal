//
//  G2pPortalApp.swift
//  G2pPortal
//
//  Created by Abrar Hamim on 22/4/26.
//

import SwiftUI

extension Color {
    init(hex: String) {
        let scanner = Scanner(string: hex)
        scanner.currentIndex = hex.startIndex
        var rgb: UInt64 = 0
        scanner.scanHexInt64(&rgb)
        let r = Double((rgb >> 16) & 0xFF) / 255.0
        let g = Double((rgb >> 8) & 0xFF) / 255.0
        let b = Double(rgb & 0xFF) / 255.0
        self.init(red: r, green: g, blue: b)
    }

    static let g2pBg = Color(hex: "0a0e1a")
    static let g2pCard = Color(hex: "111726")
    static let g2pElevated = Color(hex: "1a2133")
    static let g2pAccent = Color(hex: "6366f1")
    static let g2pSuccess = Color(hex: "10b981")
    static let g2pWarning = Color(hex: "f59e0b")
    static let g2pDanger = Color(hex: "ef4444")
    static let g2pPurple = Color(hex: "a855f7")
    static let g2pCyan = Color(hex: "06b6d4")
    static let g2pPink = Color(hex: "ec4899")
    static let g2pOrange = Color(hex: "f97316")
    static let g2pTextMuted = Color(hex: "8a94a8")

    static func pLDDTColor(_ value: Double?) -> Color {
        guard let v = value else { return g2pTextMuted }
        if v >= 90 { return g2pAccent }
        if v >= 70 { return g2pSuccess }
        if v >= 50 { return g2pWarning }
        return g2pDanger
    }

    static func ssColor(_ letter: Character?) -> Color {
        switch letter {
        case "H", "G": return g2pPink
        case "E", "B": return g2pCyan
        default: return g2pTextMuted.opacity(0.4)
        }
    }

    static func domainColor(_ source: String?) -> Color {
        switch source {
        case "domain": return g2pAccent
        case "repeat": return g2pPurple
        case "signal": return g2pWarning
        case "transmembrane": return g2pDanger
        case "topological": return g2pCyan
        default: return g2pTextMuted
        }
    }
}
