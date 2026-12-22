import Foundation
import Testing

/// Painted scenes have their own 2 MB limit (`FD #32`, Q7), apart from the 12 MB mascot limit. So they live in `Scene`
/// in the asset catalog, never under `Mascot`.
@Suite("Painted scene art stays small")
struct SceneArtBudgetTests {
    @Test("Every file of the scene art together stays under 2 MB, and every picture is there")
    func sceneArtFitsItsLimit() throws {
        let scene = (1...4).reduce(URL(fileURLWithPath: #filePath)) { url, _ in url.deletingLastPathComponent() }
            .appendingPathComponent("LittleRhythmApp/Resources/Assets.xcassets/Scene")
        var sizes: [String: Int] = [:]
        for path in try FileManager.default.subpathsOfDirectory(atPath: scene.path) {
            let file = try FileManager.default.attributesOfItem(atPath: scene.appendingPathComponent(path).path)
            if file[.type] as? FileAttributeType == .typeRegular { sizes[path] = file[.size] as? Int ?? 0 }
        }
        for (name, type) in [("scene_shore_day", "heic"), ("scene_shore_night", "heic"), ("scene_shore_moon", "png")] {
            #expect(sizes["\(name).imageset/\(name).\(type)", default: 0] > 0, "\(name) is missing")
        }
        let total = sizes.values.reduce(0, +)
        #expect(total <= 2_000_000, "The scene art is \(total) bytes, the limit is 2,000,000")
    }
}
