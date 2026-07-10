//
//  G2pPortalApp.swift
//  G2pPortal
//
//  Created by Abrar Hamim on 22/4/26.
//

import Foundation

enum TSVParser: Sendable {
    static func parse(_ text: String) -> [[String: String]] {
        let lines = text.components(separatedBy: "\n")
            .filter { !$0.isEmpty }
        guard lines.count >= 2 else { return [] }

        let headers = lines[0].components(separatedBy: "\t")

        return lines.dropFirst().map { line in
            let values = line.components(separatedBy: "\t")
            var dict: [String: String] = [:]
            for (idx, header) in headers.enumerated() {
                let value = idx < values.count ? values[idx] : ""
                dict[header] = value.trimmingCharacters(in: .whitespaces)
            }
            return dict
        }
    }

    static func optionalString(_ row: [String: String], _ column: String) -> String? {
        let v = row[column] ?? ""
        return v.isEmpty ? nil : v
    }

    static func optionalDouble(_ row: [String: String], _ column: String) -> Double? {
        guard let s = optionalString(row, column) else { return nil }
        return Double(s)
    }
}
