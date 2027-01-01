// swift-tools-version: 6.2
// The swift-tools-version declares the minimum version of Swift required to build this package.

import PackageDescription

let package = Package(
    name: "FeedLibrary",
    platforms: [.iOS(.v26), .watchOS(.v26)],
    products: [
        .library(name: "FeedLibrary", targets: ["FeedLibrary"])
    ],
	dependencies: [
        .package(name: "MacMagazineLibrary", path: "../MacMagazineLibrary")
	],
    targets: [
        .target(name: "FeedLibrary",
				dependencies: [
                    "MacMagazineLibrary"
                ]),
        .testTarget(name: "FeedLibraryTests",
                    dependencies: ["FeedLibrary"],
                    resources: [.process("Resources")])
    ]
)
