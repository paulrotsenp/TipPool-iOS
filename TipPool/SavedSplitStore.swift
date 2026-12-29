import Foundation
import Observation

// Keeps the list of saved tip splits.
@Observable
class SavedSplitStore {
    var savedSplits: [SavedSplit] = []
    private let fileURL = URL.documentsDirectory.appending(path: "savedSplits.json")

    init() {
        load()
    }

    func add(result: TipDistribution) {
        let newSplit = SavedSplit(id: UUID(), date: Date(), result: result)

        // Put the newest split first.
        savedSplits.insert(newSplit, at: 0)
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
