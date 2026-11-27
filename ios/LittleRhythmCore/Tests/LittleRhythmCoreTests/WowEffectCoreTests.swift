import Foundation
import Testing

@testable import LittleRhythmCore

@Suite("WOW-001 — First-Log Settle Pref Backward Compat & Visual Export Purge")
struct WowEffectCoreTests {
    @Test("UserPreferences decodes legacy JSON without hasPlayedFirstLogSettle as false and round-trips true")
    func userPreferencesFirstLogSettleBackwardCompat() throws {
        let legacyJSON = Data("{\"hasCompletedOnboarding\":true}".utf8)
        let decoded = try JSONDecoder().decode(UserPreferences.self, from: legacyJSON)
        #expect(decoded.hasCompletedOnboarding == true)
        #expect(decoded.hasPlayedFirstLogSettle == false)

        var updated = decoded
        updated.hasPlayedFirstLogSettle = true
        let reencoded = try JSONDecoder().decode(UserPreferences.self, from: JSONEncoder().encode(updated))
        #expect(reencoded.hasPlayedFirstLogSettle == true)
    }

    @Test("DatabaseLocator.visualExportTempDirectoryURL is isolated from CSV purgeTemporaryExportFiles")
    func visualExportDirectoryPurgeIsolation() throws {
        let csvDir = DatabaseLocator.exportTempDirectoryURL()
        let visualDir = DatabaseLocator.visualExportTempDirectoryURL()
        try FileManager.default.createDirectory(at: csvDir, withIntermediateDirectories: true)
        try FileManager.default.createDirectory(at: visualDir, withIntermediateDirectories: true)

        let csvFile = csvDir.appendingPathComponent("test.csv")
        let pngFile = visualDir.appendingPathComponent("sticker.png")
        try Data("a,b".utf8).write(to: csvFile)
        try Data([0x89, 0x50, 0x4E, 0x47]).write(to: pngFile)

        // Simulates RootView scenePhase == .background purge: visual PNG must survive!
        DatabaseLocator.purgeTemporaryExportFiles()
        #expect(!FileManager.default.fileExists(atPath: csvFile.path))
        #expect(FileManager.default.fileExists(atPath: pngFile.path))

        // Sheet dismiss / launch / erase purge removes visual-exports cleanly.
        DatabaseLocator.purgeVisualExportTempFiles()
        #expect(!FileManager.default.fileExists(atPath: pngFile.path))
    }
}
