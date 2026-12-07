// swift-tools-version:6.2

import PackageDescription

let package = Package(
    name: "LyricsKit",
    platforms: [
        .macOS(.v10_15),
    ],
    products: [
        .library(
            name: "LyricsKit",
            targets: ["LyricsKit"]
        ),
    ],
    dependencies: [
        .package(url: "https://github.com/ddddxxx/Regex", from: "1.0.1"),
        .package(url: "https://github.com/MxIris-Library-Forks/SwiftCF", from: "0.2.2"),
        // Cap below 1.1.6: 1.1.6+ requires swift-collections 1.7+, and 1.7.x
        // does not compile against the Swift 6.4 stdlib shipped with
        // Xcode 27.0 beta (it expects a BorrowingIteratorProtocol with a
        // `Failure` parameter that this toolchain does not have yet).
        .package(url: "https://github.com/apple/swift-async-algorithms", "1.0.0"..<"1.1.6"),
        // swift-collections is not used directly, but it is pinned here so the
        // transitive copy stays below 1.7.0 for the same toolchain reason.
        .package(url: "https://github.com/apple/swift-collections.git", "1.6.0"..<"1.7.0"),
        .package(url: "https://github.com/attaswift/BigInt", from: "5.6.0"),
        .package(url: "https://github.com/krzyzanowskim/CryptoSwift", from: "1.9.0"),
        .package(url: "https://github.com/Mx-Iris/FrameworkToolbox", from: "0.6.3"),
    ],
    targets: [
        .target(
            name: "LyricsKit",
            dependencies: [
                "LyricsCore",
                "LyricsService",
                "LyricsServiceUI",
            ]
        ),
        .target(
            name: "LyricsCore",
            dependencies: [
                .product(name: "Regex", package: "Regex"),
                .product(name: "SwiftCF", package: "SwiftCF"),
                .product(name: "FoundationToolbox", package: "FrameworkToolbox"),
                .product(name: "CoreFoundationToolbox", package: "FrameworkToolbox"),
            ]
        ),
        .target(
            name: "LyricsService",
            dependencies: [
                "LyricsCore",
                .product(name: "Regex", package: "Regex"),
                .product(name: "AsyncAlgorithms", package: "swift-async-algorithms"),
                .product(name: "BigInt", package: "BigInt"),
                .product(name: "CryptoSwift", package: "CryptoSwift"),
                .product(name: "FoundationToolbox", package: "FrameworkToolbox"),
                .product(name: "CoreFoundationToolbox", package: "FrameworkToolbox"),
            ]
        ),
        .target(
            name: "LyricsServiceUI",
            dependencies: [
                "LyricsCore",
                "LyricsService",
            ]
        ),
        .testTarget(
            name: "LyricsKitTests",
            dependencies: [
                "LyricsCore",
                "LyricsService",
            ],
            resources: [
                .copy("Fixtures"),
            ]
        ),
    ],
    swiftLanguageModes: [.v5]
)
