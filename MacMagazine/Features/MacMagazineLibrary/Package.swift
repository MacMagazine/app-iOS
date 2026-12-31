// swift-tools-version: 6.2
// The swift-tools-version declares the minimum version of Swift required to build this package.

import PackageDescription

let package = Package(
    name: "MacMagazineLibrary",
    platforms: [.iOS(.v26), .watchOS(.v26)],
    products: [
        .library(name: "MacMagazineLibrary", targets: ["MacMagazineLibrary"]),
        .library(name: "MacMagazineAnalytics", targets: ["MacMagazineAnalytics"])
    ],
    dependencies: [
        .package(url: "https://github.com/cassio-rossi/Libraries.git", branch: "main"),
        .package(url: "https://github.com/firebase/firebase-ios-sdk", from: "12.0.0")
    ],
    targets: [
        .target(name: "MacMagazineLibrary",
                dependencies: [
                    .product(name: "Storage", package: "Libraries")
                ],
                resources: [.process("Resources")]),
        .target(name: "MacMagazineAnalytics",
                dependencies: [
                    "MacMagazineLibrary",
                    .product(name: "FirebaseAnalytics", package: "firebase-ios-sdk"),
                    .product(name: "FirebaseCore", package: "firebase-ios-sdk")
                ]),
        .testTarget(name: "MacMagazineLibraryTests",
                    dependencies: ["MacMagazineLibrary", "MacMagazineAnalytics"])
    ]
)
