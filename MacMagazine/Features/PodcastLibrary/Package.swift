// swift-tools-version: 6.2
// The swift-tools-version declares the minimum version of Swift required to build this package.

import PackageDescription

let package = Package(
    name: "PodcastLibrary",
	platforms: [.iOS(.v26)],
    products: [
        .library(name: "PodcastLibrary", targets: ["PodcastLibrary"])
    ],
	dependencies: [
		.package(name: "FeedLibrary", path: "../FeedLibrary"),
        .package(name: "MacMagazineLibrary", path: "../MacMagazineLibrary"),
        .package(name: "MacMagazineUILibrary", path: "../MacMagazineUILibrary")
	],
    targets: [
		.target(name: "PodcastLibrary",
				dependencies: ["FeedLibrary", "MacMagazineLibrary", "MacMagazineUILibrary",
                               .product(name: "MacMagazineAnalytics", package: "MacMagazineLibrary")]),
		.testTarget(name: "PodcastTests",
                    dependencies: ["PodcastLibrary"],
                    resources: [.process("Resources")])
    ]
)
