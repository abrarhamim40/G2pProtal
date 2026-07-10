//
//  G2pPortalApp.swift
//  G2pPortal
//
//  Created by Abrar Hamim on 22/4/26.
//

import Foundation

actor ResponseCache {
    static let shared = ResponseCache()

    private let directory: URL
    private let fileManager = FileManager.default

    /// In-memory layer so repeated reads within one session skip disk entirely.
    private var memory: [String: String] = [:]

    init() {
        let base = fileManager.urls(for: .cachesDirectory, in: .userDomainMask).first
            ?? URL(fileURLWithPath: NSTemporaryDirectory())
        directory = base.appendingPathComponent("g2p-response-cache", isDirectory: true)
        try? fileManager.createDirectory(at: directory, withIntermediateDirectories: true)
    }

    /// Cached payload for a key, or nil if not cached.
    func text(for key: String) -> String? {
        if let hit = memory[key] { return hit }
        let url = fileURL(for: key)
        guard let data = try? Data(contentsOf: url),
              let text = String(data: data, encoding: .utf8) else { return nil }
        memory[key] = text
        return text
    }

    /// Store a successful payload. Empty strings are ignored so a transient
    /// empty/error response never gets stuck in the permanent cache.
    func store(_ text: String, for key: String) {
        guard !text.isEmpty else { return }
        memory[key] = text
        let url = fileURL(for: key)
        try? text.data(using: .utf8)?.write(to: url, options: .atomic)
    }

    /// Whether a payload for this key already exists (memory or disk).
    func contains(key: String) -> Bool {
        if memory[key] != nil { return true }
        return fileManager.fileExists(atPath: fileURL(for: key).path)
    }

    /// Wipe everything — forces the next searches to re-hit the API.
    func clear() {
        memory.removeAll()
        try? fileManager.removeItem(at: directory)
        try? fileManager.createDirectory(at: directory, withIntermediateDirectories: true)
    }

    // MARK: - Helpers

    private func fileURL(for key: String) -> URL {
        directory.appendingPathComponent("\(stableHash(key)).cache")
    }

    /// Deterministic FNV-1a 64-bit hash → hex. Stable across launches
    /// (unlike Swift's `Hashable`, which is seeded per-process).
    private func stableHash(_ s: String) -> String {
        var hash: UInt64 = 0xcbf2_9ce4_8422_2325
        for byte in s.utf8 {
            hash ^= UInt64(byte)
            hash = hash &* 0x0000_0100_0000_01b3
        }
        return String(hash, radix: 16)
    }
}
