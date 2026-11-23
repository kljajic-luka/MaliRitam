// swift-tools-version: 6.0

import PackageDescription

var packageProducts: [Product] = [
    .library(name: "LittleRhythmCore", targets: ["LittleRhythmCore"]),
    .library(name: "RhythmDomain", targets: ["RhythmDomain"]),
    .library(name: "RhythmContent", targets: ["RhythmContent"]),
    .library(name: "RhythmSharedBridge", targets: ["RhythmSharedBridge"]),
    .library(name: "RhythmStorage", targets: ["RhythmStorage"]),
]

var storageDeps: [Target.Dependency] = [
    "RhythmDomain",
    "RhythmContent",
    "RhythmSharedBridge",
]

var umbrellaDeps: [Target.Dependency] = [
    "RhythmDomain",
    "RhythmContent",
    "RhythmSharedBridge",
    "RhythmStorage",
]

var testDeps: [Target.Dependency] = ["LittleRhythmCore"]

var packageTargets: [Target] = [
    .target(
        name: "RhythmDomain",
        dependencies: [],
        swiftSettings: [.swiftLanguageMode(.v6)]
    ),
    .target(
        name: "RhythmContent",
        dependencies: ["RhythmDomain"],
        swiftSettings: [.swiftLanguageMode(.v6)]
    ),
    .target(
        name: "RhythmSharedBridge",
        dependencies: ["RhythmDomain", "RhythmContent"],
        swiftSettings: [.swiftLanguageMode(.v6)]
    ),
]

#if os(Linux)
storageDeps.append("CSQLite")
testDeps.append("CSQLite")
packageTargets.append(.systemLibrary(name: "CSQLite"))
#endif

packageTargets.append(
    .target(
        name: "RhythmStorage",
        dependencies: storageDeps,
        swiftSettings: [.swiftLanguageMode(.v6)]
    )
)

#if !os(Linux)
packageProducts.append(.library(name: "RhythmBackup", targets: ["RhythmBackup"]))
umbrellaDeps.append("RhythmBackup")
packageTargets.append(
    .target(
        name: "RhythmBackup",
        dependencies: ["RhythmDomain", "RhythmSharedBridge", "RhythmStorage"],
        swiftSettings: [.swiftLanguageMode(.v6)]
    )
)
#endif

packageTargets.append(
    .target(
        name: "LittleRhythmCore",
        dependencies: umbrellaDeps,
        swiftSettings: [.swiftLanguageMode(.v6)]
    )
)

packageTargets.append(
    .testTarget(
        name: "LittleRhythmCoreTests",
        dependencies: testDeps,
        swiftSettings: [.swiftLanguageMode(.v6)]
    )
)

#if !os(Linux)
packageTargets.append(
    .executableTarget(
        name: "LittleRhythmCoreCLIHarness",
        dependencies: ["LittleRhythmCore"],
        path: "Tools/CoreTestRunner",
        swiftSettings: [.swiftLanguageMode(.v6)]
    )
)
#endif

let package = Package(
    name: "LittleRhythmCore",
    defaultLocalization: "sr-Latn",
    platforms: [
        .iOS(.v17),
        .macOS(.v14),
    ],
    products: packageProducts,
    dependencies: [],
    targets: packageTargets
)
