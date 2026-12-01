// swift-tools-version: 6.0
import PackageDescription

let package = Package(
    name: "s2j-cli-manager",
    defaultLocalization: "en",
    platforms: [.macOS("15.0")],
    products: [
        .library(name: "CLIManagerCore", targets: ["CLIManagerCore"]),
        .library(name: "CLIManagerAdapters", targets: ["CLIManagerAdapters"]),
        .library(name: "CLIManagerMaintenance", targets: ["CLIManagerMaintenance"]),
        .library(name: "CLIManagerUI", targets: ["CLIManagerUI"]),
    ],
    dependencies: [
        .package(
            url: "https://github.com/stein2nd/s2j-cozy-brew.git",
            revision: "3ab8e55cf5a5c1f5c45cdd6b8a043857f7043cdd"
        ),
        .package(url: "https://github.com/stein2nd/s2j-source-list.git", branch: "main"),
        .package(url: "https://github.com/stein2nd/s2j-about-window.git", branch: "main"),
    ],
    targets: [
        .target(name: "CLIManagerCore", dependencies: []),
        .target(
            name: "CLIManagerAdapters",
            dependencies: ["CLIManagerCore"]
        ),
        .target(
            name: "CLIManagerMaintenance",
            dependencies: [
                "CLIManagerCore",
                "CLIManagerAdapters",
                .product(name: "S2JMaintenanceStore", package: "s2j-cozy-brew"),
            ]
        ),
        .target(
            name: "CLIManagerUI",
            dependencies: [
                "CLIManagerCore",
                "CLIManagerMaintenance",
                "CLIManagerAdapters",
                .product(name: "S2JMaintenanceStore", package: "s2j-cozy-brew"),
                .product(name: "S2JSourceList", package: "s2j-source-list"),
                .product(name: "S2JAboutWindow", package: "s2j-about-window"),
            ]
        ),
        .testTarget(
            name: "CLIManagerAdaptersTests",
            dependencies: ["CLIManagerAdapters", "CLIManagerCore"]
        ),
        .testTarget(
            name: "CLIManagerMaintenanceTests",
            dependencies: [
                "CLIManagerMaintenance",
                .product(name: "S2JMaintenanceStore", package: "s2j-cozy-brew"),
            ],
            resources: [.copy("Fixtures")]
        ),
    ]
)
