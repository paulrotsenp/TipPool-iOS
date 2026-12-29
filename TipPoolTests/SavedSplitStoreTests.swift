//
//  SavedSplitStoreTests.swift
//  TipPool
//
//  Created by Paul Rotsen Piandong on 12/29/26.
//

import XCTest
@testable import TipPool

final class SavedSplitStoreTests: XCTestCase {
    func testSavedSplitsSurviveRestartAndDelete() throws {
        let fileURL = FileManager.default.temporaryDirectory
            .appending(path: "\(UUID().uuidString).json")
        defer { try? FileManager.default.removeItem(at: fileURL) }

        let ana = Employee(name: "Ana", hours: 5, minutes: 0)
        let result = try TipCalculator.distribute(totalCents: 10_000, among: [ana])

        // Save a split.
        let store = SavedSplitStore(fileURL: fileURL)
        store.add(result: result)

        // A new store is like restarting the app.
        let restarted = SavedSplitStore(fileURL: fileURL)
        XCTAssertEqual(restarted.savedSplits.count, 1)
        XCTAssertEqual(restarted.savedSplits.first?.result, result)

        // Delete it, then restart again.
        let split = try XCTUnwrap(restarted.savedSplits.first)
        restarted.delete(split: split)
        XCTAssertTrue(SavedSplitStore(fileURL: fileURL).savedSplits.isEmpty)
    }
}
