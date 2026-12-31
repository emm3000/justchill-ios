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
        .library(name: "FeatureLoan", targets: ["FeatureLoan"]),
        .library(name: "FeatureReport", targets: ["FeatureReport"]),
        .library(name: "FeatureSettings", targets: ["FeatureSettings"]),
        .library(name: "FeatureTransaction", targets: ["FeatureTransaction"]),
        .library(name: "FeatureWelcome", targets: ["FeatureWelcome"]),
    ],
    dependencies: [
        .package(path: "../Core")
    ],
    targets: [
        .target(
            name: "CoreUI",
            dependencies: [.product(name: "CoreDomain", package: "Core")],
            swiftSettings: swiftSettings
        ),
        .target(
            name: "FeatureLoan",
            dependencies: [
                "CoreUI",
                .product(name: "CoreDomain", package: "Core"),
                // Only for the previews, inside `#if DEBUG`.
                .product(name: "CoreTesting", package: "Core"),
            ],
            exclude: ["CLAUDE.md"],
            swiftSettings: swiftSettings
        ),
        .target(
            name: "FeatureReport",
            dependencies: [
                "CoreUI",
                .product(name: "CoreDomain", package: "Core"),
                // Only for the previews, inside `#if DEBUG`.
                .product(name: "CoreTesting", package: "Core"),
            ],
            exclude: ["CLAUDE.md"],
            swiftSettings: swiftSettings
        ),
        .target(
            name: "FeatureSettings",
            dependencies: [
                "CoreUI",
                .product(name: "CoreDomain", package: "Core"),
                // Only for the previews, inside `#if DEBUG`.
                .product(name: "CoreTesting", package: "Core"),
            ],
            exclude: ["CLAUDE.md"],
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
        .target(
            name: "FeatureWelcome",
            dependencies: [
                "CoreUI",
                .product(name: "CoreDomain", package: "Core"),
            ],
            swiftSettings: swiftSettings
        ),
        .testTarget(
            name: "CoreUITests",
            dependencies: [
                "CoreUI",
                .product(name: "CoreDomain", package: "Core"),
                .product(name: "CoreTesting", package: "Core"),
            ],
            swiftSettings: swiftSettings
        ),
        .testTarget(
            name: "FeatureLoanTests",
            dependencies: [
                "CoreUI",
                "FeatureLoan",
                .product(name: "CoreDomain", package: "Core"),
                .product(name: "CoreTesting", package: "Core"),
            ],
            swiftSettings: swiftSettings
        ),
        .testTarget(
            name: "FeatureReportTests",
            dependencies: [
                "CoreUI",
                "FeatureReport",
                .product(name: "CoreDomain", package: "Core"),
                .product(name: "CoreTesting", package: "Core"),
            ],
            swiftSettings: swiftSettings
        ),
        .testTarget(
            name: "FeatureSettingsTests",
            dependencies: [
                "CoreUI",
                "FeatureSettings",
                .product(name: "CoreDomain", package: "Core"),
                .product(name: "CoreTesting", package: "Core"),
            ],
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
        .testTarget(
            name: "FeatureWelcomeTests",
            dependencies: [
                "FeatureWelcome",
                .product(name: "CoreDomain", package: "Core"),
                .product(name: "CoreTesting", package: "Core"),
            ],
            swiftSettings: swiftSettings
        ),
    ]
)
