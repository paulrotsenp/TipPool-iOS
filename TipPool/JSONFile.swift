import Foundation

/// Reads and writes one list or setting as a file on the phone.
struct JSONFile<Value: Codable> {
    let url: URL

    // A second copy, for lists that can't be typed again.
    private var backup: JSONFile { JSONFile(url: url.appendingPathExtension("backup")) }

    private var exists: Bool { FileManager.default.fileExists(atPath: url.path) }

    /// Nil when nothing was saved yet.
    func load() -> Value? {
        guard let data = try? Data(contentsOf: url) else { return nil }
        return try? JSONDecoder().decode(Value.self, from: data)
    }

    /// Atomic means the old file stays until the new one is complete.
    func save(_ value: Value) throws {
        try JSONEncoder().encode(value).write(to: url, options: .atomic)
    }

    func saveWithBackup(_ value: Value) throws {
        try save(value)
        try? backup.save(value)
    }

    /// Uses the second copy when the first is damaged. Throws when both are.
    func loadWithBackup() throws -> Value? {
        if let value = load() ?? backup.load() { return value }
        guard exists || backup.exists else { return nil }

        // Move the damaged file aside, so the next save can't erase it.
        try? FileManager.default.moveItem(at: url, to: url.appendingPathExtension("damaged-\(UUID().uuidString)"))
        throw CocoaError(.fileReadCorruptFile)
    }
}
