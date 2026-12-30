// swift-tools-version: 6.2
// The swift-tools-version declares the minimum version of Swift required to build this package.

import PackageDescription

let package = Package(
    name: "MacMagazineUILibrary",
    platforms: [.iOS(.v26)],
    products: [
        .library(name: "MacMagazineUILibrary", targets: ["MacMagazineUILibrary"])
    ],
    dependencies: [
        .package(name: "MacMagazineLibrary", path: "../MacMagazineLibrary"),
        .package(url: "https://github.com/cassio-rossi/Libraries.git", branch: "main"),
        .package(url: "https://github.com/onevcat/Kingfisher.git", from: "8.0.0")
    ],
    targets: [
        .target(name: "MacMagazineUILibrary",
                dependencies: ["MacMagazineLibrary",
                    .product(name: "UIComponents", package: "Libraries"),
                    .product(name: "Kingfisher", package: "Kingfisher"),
                    .product(name: "Network", package: "Libraries")
                ]),
        .testTarget(name: "MacMagazineUILibraryTests",
                    dependencies: ["MacMagazineUILibrary"])
    ]
)
