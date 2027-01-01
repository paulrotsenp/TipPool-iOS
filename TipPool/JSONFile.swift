import Foundation

/// Reads and writes one list or setting as a file on the phone.
struct JSONFile<Value: Codable> {
    let url: URL

    /// Nil when nothing was saved yet.
    func load() -> Value? {
        guard let data = try? Data(contentsOf: url) else { return nil }
        return try? JSONDecoder().decode(Value.self, from: data)
    }

    /// Atomic means the old file stays until the new one is complete.
    func save(_ value: Value) throws {
        try JSONEncoder().encode(value).write(to: url, options: .atomic)
    }
}
