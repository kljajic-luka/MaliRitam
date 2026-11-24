import Foundation
import RhythmDomain

#if canImport(Darwin)
import Darwin
#elseif canImport(Glibc)
import Glibc
#elseif canImport(Musl)
import Musl
#endif

extension PendingIntentSpool {
    static func makeEncoder() -> JSONEncoder {
        let encoder = JSONEncoder()
        encoder.dateEncodingStrategy = .iso8601
        encoder.outputFormatting = [.sortedKeys]
        return encoder
    }

    static func makeDecoder() -> JSONDecoder {
        let decoder = JSONDecoder()
        decoder.dateDecodingStrategy = .iso8601
        return decoder
    }

    public static func encodeLine(_ operation: PendingIntentOp) throws -> String {
        let data = try makeEncoder().encode(operation)
        guard let line = String(data: data, encoding: .utf8), !line.contains("\n") else {
            throw StorageError.queryFailed("PendingIntentOp JSONL encoding failed")
        }
        return line
    }

    static func ensureParentDirectoryExists(for fileURL: URL) throws {
        let dirURL = fileURL.deletingLastPathComponent()
        let fileManager = FileManager.default
        var isDirectory: ObjCBool = false
        if fileManager.fileExists(atPath: dirURL.path, isDirectory: &isDirectory) {
            if !isDirectory.boolValue {
                throw StorageError.openFailed("Spool parent path is not a directory")
            }
            return
        }
        try fileManager.createDirectory(
            at: dirURL,
            withIntermediateDirectories: true,
            attributes: [.posixPermissions: 0o700]
        )
        _ = chmod(dirURL.path, 0o700)
    }

    static func withExclusiveFileLock<Result>(
        for spoolFileURL: URL,
        body: () throws -> Result
    ) throws -> Result {
        try ensureParentDirectoryExists(for: spoolFileURL)
        let lockURL = spoolFileURL.deletingLastPathComponent()
            .appendingPathComponent("PendingIntentOps.lock", isDirectory: false)
        if !FileManager.default.fileExists(atPath: lockURL.path) {
            try? writeClassCStagingFile(Data(), to: lockURL)
            try? applySpoolSecurityAttributes(to: lockURL)
        }
        let lockDescriptor = open(lockURL.path, O_CREAT | O_RDWR, 0o600)
        guard lockDescriptor >= 0 else {
            let code = errno
            throw StorageError.openFailed("PendingIntentOps lock open failed (errno \(code))")
        }
        defer { _ = close(lockDescriptor) }

        guard flock(lockDescriptor, LOCK_EX) == 0 else {
            let code = errno
            throw StorageError.openFailed("PendingIntentOps flock failed (errno \(code))")
        }
        defer { _ = flock(lockDescriptor, LOCK_UN) }

        return try body()
    }

    static func readPendingUnlocked(from fileURL: URL) throws -> PendingSpoolReadResult {
        let rawLines = try readRawNonEmptyLines(from: fileURL)
        if rawLines.isEmpty {
            return PendingSpoolReadResult(operations: [], malformedLineCount: 0)
        }
        let decoder = makeDecoder()
        var operations: [PendingIntentOp] = []
        var seenIds = Set<UUID>()
        var malformedCount = 0

        for line in rawLines {
            guard let data = line.data(using: .utf8),
                let decoded = try? decoder.decode(PendingIntentOp.self, from: data)
            else {
                malformedCount += 1
                continue
            }
            if seenIds.insert(decoded.id).inserted {
                operations.append(decoded)
            }
        }
        return PendingSpoolReadResult(operations: operations, malformedLineCount: malformedCount)
    }

    static func acknowledgeUnlocked(
        at fileURL: URL,
        processedIds: Set<UUID>,
        dropMalformedLines: Bool
    ) throws {
        let rawLines = try readRawNonEmptyLines(from: fileURL)
        if rawLines.isEmpty {
            removeSpoolAndStagingUnlocked(at: fileURL)
            return
        }
        let decoder = makeDecoder()
        var remainingLines: [String] = []
        for line in rawLines {
            guard let data = line.data(using: .utf8),
                let decoded = try? decoder.decode(PendingIntentOp.self, from: data)
            else {
                if !dropMalformedLines {
                    remainingLines.append(line)
                }
                continue
            }
            if !processedIds.contains(decoded.id) {
                remainingLines.append(line)
            }
        }
        if remainingLines.isEmpty {
            removeSpoolAndStagingUnlocked(at: fileURL)
        } else {
            try writeLinesAtomicallyAndSync(remainingLines, to: fileURL)
        }
    }

    static func removeSpoolAndStagingUnlocked(at fileURL: URL) {
        let fileManager = FileManager.default
        if fileManager.fileExists(atPath: fileURL.path) {
            try? fileManager.removeItem(at: fileURL)
        }
        let dirURL = fileURL.deletingLastPathComponent()
        let stagingPrefix = "\(fileURL.lastPathComponent).tmp."
        guard
            let items = try? fileManager.contentsOfDirectory(
                at: dirURL,
                includingPropertiesForKeys: nil,
                options: [.skipsHiddenFiles]
            )
        else {
            return
        }
        for item in items where item.lastPathComponent.hasPrefix(stagingPrefix) {
            try? fileManager.removeItem(at: item)
        }
    }

    static func readRawNonEmptyLines(from fileURL: URL) throws -> [String] {
        guard FileManager.default.fileExists(atPath: fileURL.path) else {
            return []
        }
        let data = try Data(contentsOf: fileURL)
        guard !data.isEmpty else { return [] }
        let text = String(decoding: data, as: UTF8.self)
        return
            text
            .split(whereSeparator: \.isNewline)
            .map { $0.trimmingCharacters(in: .whitespacesAndNewlines) }
            .filter { !$0.isEmpty }
    }

    static func writeLinesAtomicallyAndSync(_ lines: [String], to destinationURL: URL) throws {
        let dirURL = destinationURL.deletingLastPathComponent()
        let stagingName = "\(destinationURL.lastPathComponent).tmp.\(UUID().uuidString)"
        let stagingURL = dirURL.appendingPathComponent(stagingName, isDirectory: false)
        let payloadText = lines.joined(separator: "\n") + "\n"
        guard let payloadData = payloadText.data(using: .utf8) else {
            throw StorageError.openFailed("PendingIntentOps UTF-8 encoding failed")
        }

        do {
            try writeClassCStagingFile(payloadData, to: stagingURL)
            try applySpoolSecurityAttributes(to: stagingURL)
            try syncFileDescriptor(at: stagingURL)
            guard rename(stagingURL.path, destinationURL.path) == 0 else {
                let code = errno
                throw StorageError.openFailed("PendingIntentOps atomic rename failed (errno \(code))")
            }
            try applyBackupExclusionIfSupported(to: destinationURL)
            bestEffortSyncDirectory(at: dirURL)
        } catch {
            try? FileManager.default.removeItem(at: stagingURL)
            throw error
        }
    }

    private static func writeClassCStagingFile(_ data: Data, to stagingURL: URL) throws {
        #if os(iOS)
        let options: Data.WritingOptions = [.completeFileProtectionUntilFirstUserAuthentication]
        #else
        let options: Data.WritingOptions = []
        #endif
        try data.write(to: stagingURL, options: options)
        _ = chmod(stagingURL.path, 0o600)
    }

    private static func applySpoolSecurityAttributes(to fileURL: URL) throws {
        try applyBackupExclusionIfSupported(to: fileURL)
        #if os(iOS)
        do {
            try FileManager.default.setAttributes(
                [.protectionKey: FileProtectionType.completeUntilFirstUserAuthentication],
                ofItemAtPath: fileURL.path
            )
        } catch {
            throw StorageError.fileProtectionFailed(error.localizedDescription)
        }
        #endif
    }

    private static func applyBackupExclusionIfSupported(to fileURL: URL) throws {
        #if canImport(Darwin)
        var targetURL = fileURL
        var values = URLResourceValues()
        values.isExcludedFromBackup = true
        do {
            try targetURL.setResourceValues(values)
        } catch {
            throw StorageError.backupExclusionFailed(error.localizedDescription)
        }
        #else
        _ = fileURL
        #endif
    }

    private static func syncFileDescriptor(at fileURL: URL) throws {
        let fileDescriptor = open(fileURL.path, O_RDWR)
        guard fileDescriptor >= 0 else {
            let code = errno
            throw StorageError.openFailed("PendingIntentOps open for fsync failed (errno \(code))")
        }
        defer { _ = close(fileDescriptor) }

        #if canImport(Darwin)
        if fcntl(fileDescriptor, F_FULLFSYNC) != 0 && fsync(fileDescriptor) != 0 {
            let code = errno
            throw StorageError.openFailed("PendingIntentOps fsync failed (errno \(code))")
        }
        #else
        guard fsync(fileDescriptor) == 0 else {
            let code = errno
            throw StorageError.openFailed("PendingIntentOps fsync failed (errno \(code))")
        }
        #endif
    }

    private static func bestEffortSyncDirectory(at directoryURL: URL) {
        let directoryDescriptor = open(directoryURL.path, O_RDONLY)
        guard directoryDescriptor >= 0 else { return }
        _ = fsync(directoryDescriptor)
        _ = close(directoryDescriptor)
    }
}
