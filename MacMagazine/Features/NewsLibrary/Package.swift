// swift-tools-version: 6.2
// The swift-tools-version declares the minimum version of Swift required to build this package.

import PackageDescription

let package = Package(
    name: "NewsLibrary",
	platforms: [.iOS(.v26)],
    products: [
        .library(name: "NewsLibrary", targets: ["NewsLibrary"])
    ],
	dependencies: [
		.package(name: "FeedLibrary", path: "../FeedLibrary"),
        .package(name: "SettingsLibrary", path: "../SettingsLibrary"),
        .package(name: "MacMagazineLibrary", path: "../MacMagazineLibrary"),
        .package(name: "MacMagazineUILibrary", path: "../MacMagazineUILibrary")
	],
    targets: [
		.target(name: "NewsLibrary",
				dependencies: ["FeedLibrary", "MacMagazineLibrary", "MacMagazineUILibrary",
                               "SettingsLibrary",
                               .product(name: "MacMagazineAnalytics", package: "MacMagazineLibrary")]),
		.testTarget(name: "NewsLibraryTests",
                    dependencies: ["NewsLibrary"],
                    resources: [.process("Resources")])
    ]
)
