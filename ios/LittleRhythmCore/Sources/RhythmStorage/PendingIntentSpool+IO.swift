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

    public static func encodeLine(_ op: PendingIntentOp) throws -> String {
        let data = try makeEncoder().encode(op)
        guard let line = String(data: data, encoding: .utf8), !line.contains("\n") else {
            throw StorageError.queryFailed("PendingIntentOp JSONL encoding failed")
        }
        return line
    }

    static func ensureParentDirectoryExists(for fileURL: URL) throws {
        let dirURL = fileURL.deletingLastPathComponent()
        let fm = FileManager.default
        var isDirectory: ObjCBool = false
        if fm.fileExists(atPath: dirURL.path, isDirectory: &isDirectory) {
            if !isDirectory.boolValue {
                throw StorageError.openFailed("Spool parent path is not a directory")
            }
            return
        }
        try fm.createDirectory(
            at: dirURL,
            withIntermediateDirectories: true,
            attributes: [.posixPermissions: 0o700]
        )
        _ = chmod(dirURL.path, 0o700)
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
        let fd = open(fileURL.path, O_RDWR)
        guard fd >= 0 else {
            let code = errno
            throw StorageError.openFailed("PendingIntentOps open for fsync failed (errno \(code))")
        }
        defer { _ = close(fd) }

        #if canImport(Darwin)
        if fcntl(fd, F_FULLFSYNC) != 0 && fsync(fd) != 0 {
            let code = errno
            throw StorageError.openFailed("PendingIntentOps fsync failed (errno \(code))")
        }
        #else
        guard fsync(fd) == 0 else {
            let code = errno
            throw StorageError.openFailed("PendingIntentOps fsync failed (errno \(code))")
        }
        #endif
    }

    private static func bestEffortSyncDirectory(at directoryURL: URL) {
        let dirFd = open(directoryURL.path, O_RDONLY)
        guard dirFd >= 0 else { return }
        _ = fsync(dirFd)
        _ = close(dirFd)
    }
}
