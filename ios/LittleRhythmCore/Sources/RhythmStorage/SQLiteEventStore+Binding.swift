import Foundation
import RhythmDomain

#if canImport(SQLite3)
import SQLite3
#else
import CSQLite
#endif

extension SQLiteEventStore {
    func prepare(_ query: String) throws -> OpaquePointer {
        let database = try requireDatabase()
        var statement: OpaquePointer?
        let resultCode = sqlite3_prepare_v2(database, query, -1, &statement, nil)
        guard resultCode == SQLITE_OK, let statement else {
            throw StorageError.queryFailed(lastError(on: database))
        }
        return statement
    }

    func stepDone(_ statement: OpaquePointer) throws {
        let database = try requireDatabase()
        let resultCode = sqlite3_step(statement)
        guard resultCode == SQLITE_DONE else {
            throw StorageError.queryFailed(lastError(on: database))
        }
    }

    func collectRows<T>(
        _ statement: OpaquePointer,
        decode: (OpaquePointer) throws -> T
    ) throws -> [T] {
        let database = try requireDatabase()
        var results: [T] = []
        while true {
            let resultCode = sqlite3_step(statement)
            if resultCode == SQLITE_ROW {
                results.append(try decode(statement))
            } else if resultCode == SQLITE_DONE {
                break
            } else {
                throw StorageError.queryFailed(lastError(on: database))
            }
        }
        return results
    }

    func fetchSingleRow<T>(
        _ statement: OpaquePointer,
        decode: (OpaquePointer) throws -> T
    ) throws -> T? {
        let database = try requireDatabase()
        let resultCode = sqlite3_step(statement)
        if resultCode == SQLITE_ROW {
            return try decode(statement)
        } else if resultCode == SQLITE_DONE {
            return nil
        } else {
            throw StorageError.queryFailed(lastError(on: database))
        }
    }

    func lastError(on database: OpaquePointer) -> String {
        String(cString: sqlite3_errmsg(database))
    }

    func bindText(_ value: String, at index: Int32, stmt statement: OpaquePointer) throws {
        let resultCode = sqlite3_bind_text(statement, index, value, -1, Self.transientDestructor)
        guard resultCode == SQLITE_OK else {
            throw StorageError.queryFailed("sqlite3_bind_text failed (\(resultCode))")
        }
    }

    func bindOptionalText(_ value: String?, at index: Int32, stmt statement: OpaquePointer) throws {
        if let value {
            try bindText(value, at: index, stmt: statement)
        } else {
            let resultCode = sqlite3_bind_null(statement, index)
            guard resultCode == SQLITE_OK else {
                throw StorageError.queryFailed("sqlite3_bind_null failed (\(resultCode))")
            }
        }
    }

    func bindDouble(_ value: Double, at index: Int32, stmt statement: OpaquePointer) throws {
        let resultCode = sqlite3_bind_double(statement, index, value)
        guard resultCode == SQLITE_OK else {
            throw StorageError.queryFailed("sqlite3_bind_double failed (\(resultCode))")
        }
    }

    func bindOptionalDouble(_ value: Double?, at index: Int32, stmt statement: OpaquePointer) throws {
        if let value {
            try bindDouble(value, at: index, stmt: statement)
        } else {
            let resultCode = sqlite3_bind_null(statement, index)
            guard resultCode == SQLITE_OK else {
                throw StorageError.queryFailed("sqlite3_bind_null failed (\(resultCode))")
            }
        }
    }

    func bindInt(_ value: Int, at index: Int32, stmt statement: OpaquePointer) throws {
        let resultCode = sqlite3_bind_int64(statement, index, sqlite3_int64(value))
        guard resultCode == SQLITE_OK else {
            throw StorageError.queryFailed("sqlite3_bind_int64 failed (\(resultCode))")
        }
    }

    func bindOptionalInt(_ value: Int?, at index: Int32, stmt statement: OpaquePointer) throws {
        if let value {
            try bindInt(value, at: index, stmt: statement)
        } else {
            let resultCode = sqlite3_bind_null(statement, index)
            guard resultCode == SQLITE_OK else {
                throw StorageError.queryFailed("sqlite3_bind_null failed (\(resultCode))")
            }
        }
    }

    func columnText(_ statement: OpaquePointer, index: Int32) -> String? {
        guard sqlite3_column_type(statement, index) != SQLITE_NULL,
            let textPointer = sqlite3_column_text(statement, index)
        else {
            return nil
        }
        return String(cString: textPointer)
    }

    func columnOptionalDouble(_ statement: OpaquePointer, index: Int32) -> Double? {
        guard sqlite3_column_type(statement, index) != SQLITE_NULL else {
            return nil
        }
        return sqlite3_column_double(statement, index)
    }

    func columnOptionalInt(_ statement: OpaquePointer, index: Int32) -> Int? {
        guard sqlite3_column_type(statement, index) != SQLITE_NULL else {
            return nil
        }
        return Int(sqlite3_column_int64(statement, index))
    }
}
