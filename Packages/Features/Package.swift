// swift-tools-version: 6.2
import PackageDescription

let swiftSettings: [SwiftSetting] = [
    .defaultIsolation(MainActor.self),
    .enableUpcomingFeature("NonisolatedNonsendingByDefault"),
    .enableUpcomingFeature("InferIsolatedConformances"),
]

let package = Package(
    name: "Features",
    platforms: [.iOS("27.0")],
    products: [
        .library(name: "CoreUI", targets: ["CoreUI"]),
        .library(name: "FeatureTransaction", targets: ["FeatureTransaction"]),
    ],
    dependencies: [
        .package(path: "../Core")
    ],
    targets: [
        .target(
            name: "CoreUI",
            dependencies: [.product(name: "CoreDomain", package: "Core")],
            resources: [.copy("Resources/Fonts")],
            swiftSettings: swiftSettings
        ),
        .target(
            name: "FeatureTransaction",
            dependencies: [
                "CoreUI",
                .product(name: "CoreDomain", package: "Core"),
                // Only for the previews, inside `#if DEBUG`.
                .product(name: "CoreTesting", package: "Core"),
            ],
            exclude: ["CLAUDE.md"],
            swiftSettings: swiftSettings
        ),
        .testTarget(
            name: "CoreUITests",
            dependencies: ["CoreUI", .product(name: "CoreDomain", package: "Core")],
            swiftSettings: swiftSettings
        ),
        .testTarget(
            name: "FeatureTransactionTests",
            dependencies: [
                "CoreUI",
                "FeatureTransaction",
                .product(name: "CoreDomain", package: "Core"),
                .product(name: "CoreTesting", package: "Core"),
            ],
            swiftSettings: swiftSettings
        ),
    ]
)
