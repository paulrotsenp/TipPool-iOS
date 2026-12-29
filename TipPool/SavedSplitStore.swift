import Foundation
import Observation

// Keeps the list of saved tip splits.
@Observable
class SavedSplitStore {
    var savedSplits: [SavedSplit] = []
    private let fileURL: URL
    //private let fileURL = URL.documentsDirectory.appending(path: "savedSplits.json")

    init(fileURL: URL = URL.documentsDirectory.appending(path: "savedSplits.json")) {
        self.fileURL = fileURL
        load()
    }

    func add(result: TipDistribution) {
        let newSplit = SavedSplit(id: UUID(), date: Date(), result: result)

        // Put the newest split first.
        savedSplits.insert(newSplit, at: 0)
        save()
    }
    
    func delete(split: SavedSplit) {
        // Remove the split with the same id.
        savedSplits.removeAll { $0.id == split.id }

        save()
    }

    // Write the list to a file on the phone.
    private func save() {
        do {
            let data = try JSONEncoder().encode(savedSplits)
            try data.write(to: fileURL)
        } catch {
            print("Could not save: \(error)")
        }
    }

    private func load() {
        do {
            let data = try Data(contentsOf: fileURL)
            savedSplits = try JSONDecoder().decode([SavedSplit].self, from: data)
        } catch {
            print("Could not load: \(error)")
        }
    }
}
