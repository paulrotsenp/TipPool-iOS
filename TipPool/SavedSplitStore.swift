import Foundation
import Observation

// Keeps the list of saved tip splits.
@Observable
class SavedSplitStore {
    private(set) var savedSplits: [SavedSplit] = []

    // Shown to the user when saving or loading goes wrong.
    var errorMessage: String?

    private let fileURL: URL

    // A second copy, used if the first file is ever damaged.
    private var backupURL: URL { fileURL.appendingPathExtension("backup") }

    init(fileURL: URL = URL.documentsDirectory.appending(path: "savedSplits.json")) {
        self.fileURL = fileURL
        load()
    }

    // Returns true only when the split is really on the phone.
    @discardableResult
    func add(result: TipDistribution) -> Bool {
        let newSplit = SavedSplit(id: UUID(), date: Date(), result: result)

        // Put the newest split first.
        return save([newSplit] + savedSplits, problem: "This split couldn't be saved. Your iPhone may be out of storage.")
    }

    func delete(split: SavedSplit) {
        // Remove the split with the same id.
        let remaining = savedSplits.filter { $0.id != split.id }

        save(remaining, problem: "This split couldn't be deleted. Please try again.")
    }

    // Write the list to the phone first, and change the screen only if that worked.
    @discardableResult
    private func save(_ splits: [SavedSplit], problem: String) -> Bool {
        do {
            let data = try JSONEncoder().encode(splits)

            // Atomic means the old file stays until the new one is complete.
            try data.write(to: fileURL, options: .atomic)
            try? data.write(to: backupURL, options: .atomic)

            savedSplits = splits
            return true
        } catch {
            errorMessage = problem
            return false
        }
    }

    private func load() {
        let files = FileManager.default

        // Nothing has been saved yet.
        if !files.fileExists(atPath: fileURL.path) && !files.fileExists(atPath: backupURL.path) {
            return
        }

        if let splits = read(fileURL) ?? read(backupURL) {
            savedSplits = splits
            return
        }

        // Move the damaged file aside, so the next save can't erase it.
        let damagedURL = fileURL.appendingPathExtension("damaged-\(UUID().uuidString)")
        try? files.moveItem(at: fileURL, to: damagedURL)
        errorMessage = "Your saved splits couldn't be opened. New splits can still be saved."
    }

    private func read(_ url: URL) -> [SavedSplit]? {
        guard let data = try? Data(contentsOf: url) else { return nil }
        return try? JSONDecoder().decode([SavedSplit].self, from: data)
    }
}
