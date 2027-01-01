// swift-tools-version: 6.2
// The swift-tools-version declares the minimum version of Swift required to build this package.

import PackageDescription

let package = Package(
    name: "SettingsLibrary",
    platforms: [.iOS(.v26)],
    products: [
        .library(name: "SettingsLibrary", targets: ["SettingsLibrary"])
    ],
    dependencies: [
        .package(name: "MacMagazineLibrary", path: "../MacMagazineLibrary"),
        .package(name: "MacMagazineUILibrary", path: "../MacMagazineUILibrary"),
        .package(name: "MMLiveLibrary", path: "../MMLiveLibrary")
    ],
    targets: [
        .target(name: "SettingsLibrary",
                dependencies: [
                    "MacMagazineLibrary",
                    "MacMagazineUILibrary",
                    "MMLiveLibrary",
                    .product(name: "MacMagazineAnalytics", package: "MacMagazineLibrary")
                ],
                resources: [.process("Resources")]),
        .testTarget(name: "SettingsLibraryTests",
                    dependencies: ["SettingsLibrary"])
    ]
)
