#if canImport(CryptoKit)
import Foundation

/// Frozen v2 plaintext & independently encrypted AES-256-GCM (PBKDF2-HMAC-SHA256, 600,000 iterations)
/// backup fixtures. Never regenerate at runtime so backwards compatibility is verified across releases.
enum FrozenV2BackupFixture {
    static let passphrase = "frozen-v2-fixture-pass"
    static let exportedBabyId = UUID(uuid: (0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 1))
    static let exportedEventId = UUID(
        uuid: (0x33, 0x33, 0x33, 0x33, 0x33, 0x33, 0x43, 0x33, 0x83, 0x33, 0x33, 0x33, 0x33, 0x33, 0x33, 0x33)
    )
    static let exportedCareItemId = UUID(
        uuid: (0x11, 0x11, 0x11, 0x11, 0x11, 0x11, 0x41, 0x11, 0x81, 0x11, 0x11, 0x11, 0x11, 0x11, 0x11, 0x11)
    )
    static let exportedCareEntryId = UUID(
        uuid: (0x22, 0x22, 0x22, 0x22, 0x22, 0x22, 0x42, 0x22, 0x82, 0x22, 0x22, 0x22, 0x22, 0x22, 0x22, 0x22)
    )

    static let plaintextBase64: String = [
        "eyJhcHAiOiJsaXR0bGUtcmh5dGhtLWlvcyIsImFwcFZlcnNpb24iOiIxLjAiLCJiYWJpZXMiOlt7ImNy",
        "ZWF0ZWRBdFV0YyI6IjIwMjYtMTEtMjBUMDg6MDA6MDBaIiwiZmVlZGluZ01vZGUiOiJjb21ibyIsImlk",
        "IjoiMDAwMDAwMDAtMDAwMC0wMDAwLTAwMDAtMDAwMDAwMDAwMDAxIiwibmlja25hbWUiOiJadmV6ZGEi",
        "LCJ1cGRhdGVkQXRVdGMiOiIyMDI2LTExLTIwVDA4OjAwOjAwWiIsInZvbHVtZVVuaXQiOiJtbCJ9XSwi",
        "Y2FyZUVudHJpZXMiOlt7ImFjdGlvblZlcmIiOiJnaXZpbmciLCJiYWJ5SWQiOiIwMDAwMDAwMC0wMDAw",
        "LTAwMDAtMDAwMC0wMDAwMDAwMDAwMDEiLCJjYXRlZ29yeVNuYXBzaG90Ijoic3VwcGxlbWVudCIsImNy",
        "ZWF0ZWRBdFV0YyI6IjIwMjYtMTEtMjBUMDk6MDA6MDBaIiwiZW50ZXJlZFRpbWVab25lSWQiOiJFdXJv",
        "cGUvQmVsZ3JhZGUiLCJlbnRlcmVkVXRjT2Zmc2V0U2Vjb25kcyI6MzYwMCwiaWQiOiIyMjIyMjIyMi0y",
        "MjIyLTQyMjItODIyMi0yMjIyMjIyMjIyMjIiLCJpZGVtcG90ZW5jeUtleSI6ImZyb3plbi12Mi12aXRk",
        "LTEiLCJpdGVtSWQiOiIxMTExMTExMS0xMTExLTQxMTEtODExMS0xMTExMTExMTExMTEiLCJpdGVtTmFt",
        "ZVNuYXBzaG90IjoiVml0YW1pbiBEIiwicmVjb3JkZWRBdFV0YyI6IjIwMjYtMTEtMjBUMDk6MDA6MDBa",
        "IiwicmV2aXNpb24iOjEsInVwZGF0ZWRBdFV0YyI6IjIwMjYtMTEtMjBUMDk6MDA6MDBaIn1dLCJjYXJl",
        "SXRlbXMiOlt7ImFjdGlvblZlcmIiOiJnaXZpbmciLCJiYWJ5SWQiOiIwMDAwMDAwMC0wMDAwLTAwMDAt",
        "MDAwMC0wMDAwMDAwMDAwMDEiLCJjYXRlZ29yeSI6InN1cHBsZW1lbnQiLCJjcmVhdGVkQXRVdGMiOiIy",
        "MDI2LTExLTIwVDA4OjMwOjAwWiIsImlkIjoiMTExMTExMTEtMTExMS00MTExLTgxMTEtMTExMTExMTEx",
        "MTExIiwiaXNBcmNoaXZlZCI6ZmFsc2UsImlzUGlubmVkIjp0cnVlLCJuYW1lIjoiVml0YW1pbiBEIiwi",
        "cmV2aXNpb24iOjEsInVwZGF0ZWRBdFV0YyI6IjIwMjYtMTEtMjBUMDg6MzA6MDBaIn1dLCJldmVudHMi",
        "Olt7ImJhYnlJZCI6IjAwMDAwMDAwLTAwMDAtMDAwMC0wMDAwLTAwMDAwMDAwMDAwMSIsImNyZWF0ZWRB",
        "dFV0YyI6IjIwMjYtMTEtMjBUMDg6MTU6MDBaIiwiZW50ZXJlZFRpbWVab25lSWQiOiJFdXJvcGUvQmVs",
        "Z3JhZGUiLCJlbnRlcmVkVXRjT2Zmc2V0U2Vjb25kcyI6MzYwMCwiaWQiOiIzMzMzMzMzMy0zMzMzLTQz",
        "MzMtODMzMy0zMzMzMzMzMzMzMzMiLCJvY2N1cnJlZEF0VXRjIjoiMjAyNi0xMS0yMFQwODoxNTowMFoi",
        "LCJwYXlsb2FkIjp7ImRpYXBlciI6eyJfMCI6eyJkaWFwZXJUeXBlIjoid2V0In19fSwicmV2aXNpb24i",
        "OjEsInVwZGF0ZWRBdFV0YyI6IjIwMjYtMTEtMjBUMDg6MTU6MDBaIn1dLCJleHBvcnRlZEF0VXRjIjoi",
        "MjAyNi0xMS0yMFQxMDowMDowMFoiLCJwcmVmZXJlbmNlcyI6eyJhY3RpdmVCYWJ5SWQiOiIwMDAwMDAw",
        "MC0wMDAwLTAwMDAtMDAwMC0wMDAwMDAwMDAwMDEiLCJhdXRvTmlnaHRIb3Vyc0VuYWJsZWQiOnRydWUs",
        "ImJyYWluSW5zaWdodHNFbmFibGVkIjp0cnVlLCJmZWVkTGl2ZUFjdGl2aXR5RW5hYmxlZCI6ZmFsc2Us",
        "ImhhcHRpY3NFbmFibGVkIjp0cnVlLCJoYXNDb21wbGV0ZWRPbmJvYXJkaW5nIjp0cnVlLCJob21lV2lk",
        "Z2V0RW5hYmxlZCI6ZmFsc2UsImluY2x1ZGVOaWNrbmFtZUluSGFuZG9mZlNoYXJlIjpmYWxzZSwibW9t",
        "Tm90ZXNFbmFibGVkIjp0cnVlLCJvcHRpb25hbEJhYnlOaWNrbmFtZSI6Ilp2ZXpkYSIsInByZWZlcnJl",
        "ZExvY2FsZSI6InNyLUxhdG4iLCJzaG93VHVtbXlUaW1lT25Ib21lIjp0cnVlLCJzbGVlcExpdmVBY3Rp",
        "dml0eUVuYWJsZWQiOmZhbHNlLCJ0aGVtZVByZWZlcmVuY2UiOiJuaWdodCJ9LCJzY2hlbWFWZXJzaW9u",
        "IjoyfQ==",
    ].joined()

    static let encryptedEnvelopeJSON: String = [
        #"{"ciphertextB64":""#,
        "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",
        #"i3MY2w==","format":"little-rhythm-encrypted-backup","iterations":600000,"#,
        #""kdf":"pbkdf2-sha256","nonceB64":"ZWZnaGlqa2xtbm9w","#,
        #""saltB64":"AQIDBAUGBwgJCgsMDQ4PEBESExQVFhcYGRobHB0eHyA=","#,
        #""tagB64":"QSKOVu8bbUThMvx92S0hlg==","version":1}"#,
    ].joined()
}
#endif
