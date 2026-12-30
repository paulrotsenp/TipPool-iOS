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

    private func makeResult() throws -> TipDistribution {
        try TipCalculator.distribute(totalCents: 10_000, among: [Employee(name: "Ana", hours: 5, minutes: 0)])
    }

    private func makeFolder() throws -> URL {
        let folder = FileManager.default.temporaryDirectory.appending(path: UUID().uuidString)
        try FileManager.default.createDirectory(at: folder, withIntermediateDirectories: true)
        addTeardownBlock { try? FileManager.default.removeItem(at: folder) }
        return folder
    }

    func testDamagedFileUsesTheSecondCopy() throws {
        let fileURL = try makeFolder().appending(path: "splits.json")
        let store = SavedSplitStore(fileURL: fileURL)
        XCTAssertTrue(store.add(result: try makeResult()))
        XCTAssertTrue(store.add(result: try makeResult()))

        try Data("damaged".utf8).write(to: fileURL)
        let restarted = SavedSplitStore(fileURL: fileURL)
        XCTAssertEqual(restarted.savedSplits.count, 2)
        XCTAssertNil(restarted.errorMessage)

        // The next save repairs the file.
        restarted.add(result: try makeResult())
        XCTAssertEqual(SavedSplitStore(fileURL: fileURL).savedSplits.count, 3)
    }

    func testDamagedFileIsKeptWhenThereIsNoCopy() throws {
        let folder = try makeFolder()
        let fileURL = folder.appending(path: "splits.json")
        try Data("damaged".utf8).write(to: fileURL)

        let store = SavedSplitStore(fileURL: fileURL)
        XCTAssertNotNil(store.errorMessage)
        XCTAssertTrue(store.add(result: try makeResult()))

        let files = try FileManager.default.contentsOfDirectory(atPath: folder.path)
        XCTAssertTrue(files.contains { $0.contains("damaged") })
        XCTAssertEqual(SavedSplitStore(fileURL: fileURL).savedSplits.count, 1)
    }

    func testFailedSaveIsReported() throws {
        // The folder doesn't exist, so nothing can be written.
        let fileURL = try makeFolder().appending(path: "missing/splits.json")
        let store = SavedSplitStore(fileURL: fileURL)
        XCTAssertNil(store.errorMessage)

        XCTAssertFalse(store.add(result: try makeResult()))
        XCTAssertTrue(store.savedSplits.isEmpty)
        XCTAssertNotNil(store.errorMessage)
    }
}
