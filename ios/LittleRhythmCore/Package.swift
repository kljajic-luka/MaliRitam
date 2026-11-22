// swift-tools-version: 6.0

import PackageDescription

let package = Package(
    name: "LittleRhythmCore",
    defaultLocalization: "sr-Latn",
    platforms: [
        .iOS(.v17),
        .macOS(.v14)
    ],
    products: [
        .library(
            name: "LittleRhythmCore",
            targets: ["LittleRhythmCore"]
        )
    ],
    dependencies: [],
    targets: [
        .target(
            name: "LittleRhythmCore",
            dependencies: [],
            swiftSettings: [
                .swiftLanguageMode(.v6)
            ]
        ),
        .testTarget(
            name: "LittleRhythmCoreTests",
            dependencies: ["LittleRhythmCore"],
            swiftSettings: [
                .swiftLanguageMode(.v6)
            ]
        ),
        .executableTarget(
            name: "LittleRhythmCoreCLIHarness",
            dependencies: ["LittleRhythmCore"],
            path: "Tools/CoreTestRunner",
            swiftSettings: [
                .swiftLanguageMode(.v6)
            ]
        )
    ]
)
