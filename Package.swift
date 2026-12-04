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
        .library(name: "CLIManagerUIComponents", targets: ["CLIManagerUIComponents"]),
    ],
    dependencies: [
        .package(
            url: "https://github.com/stein2nd/s2j-maintenance-store.git",
            revision: "ee037e154dc7f3733dd8fbc106b1f76b5217f6a1"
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
                .product(name: "S2JMaintenanceStore", package: "s2j-maintenance-store"),
            ]
        ),
        .target(
            name: "CLIManagerUIComponents",
            dependencies: [
                "CLIManagerCore",
                "CLIManagerMaintenance",
                "CLIManagerAdapters",
                .product(name: "S2JMaintenanceStore", package: "s2j-maintenance-store"),
                .product(name: "S2JSourceList", package: "s2j-source-list"),
                .product(name: "S2JAboutWindow", package: "s2j-about-window"),
            ],
            resources: [.process("Resources")]
        ),
        .testTarget(
            name: "CLIManagerAdaptersTests",
            dependencies: ["CLIManagerAdapters", "CLIManagerCore"]
        ),
        .testTarget(
            name: "CLIManagerMaintenanceTests",
            dependencies: [
                "CLIManagerMaintenance",
                .product(name: "S2JMaintenanceStore", package: "s2j-maintenance-store"),
            ],
            resources: [.copy("Fixtures")]
        ),
    ]
)
