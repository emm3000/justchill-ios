// swift-tools-version: 6.2
import PackageDescription

let swiftSettings: [SwiftSetting] = [
    .defaultIsolation(nil),
    .enableUpcomingFeature("NonisolatedNonsendingByDefault"),
    .enableUpcomingFeature("InferIsolatedConformances"),
]

let package = Package(
    name: "Core",
    platforms: [.iOS("27.0"), .macOS("27.0")],
    products: [
        .library(name: "CoreDomain", targets: ["CoreDomain"]),
        .library(name: "CoreDatabase", targets: ["CoreDatabase"]),
        .library(name: "CoreSnapshot", targets: ["CoreSnapshot"]),
        .library(name: "CoreTesting", targets: ["CoreTesting"]),
    ],
    dependencies: [
        .package(url: "https://github.com/groue/GRDB.swift", exact: "7.11.1")
    ],
    targets: [
        .target(name: "CoreDomain", swiftSettings: swiftSettings),
        .target(
            name: "CoreDatabase",
            dependencies: ["CoreDomain", .product(name: "GRDB", package: "GRDB.swift")],
            exclude: ["CLAUDE.md"],
            swiftSettings: swiftSettings
        ),
        .target(name: "CoreSnapshot", dependencies: ["CoreDomain"], swiftSettings: swiftSettings),
        .target(name: "CoreTesting", dependencies: ["CoreDomain"], swiftSettings: swiftSettings),
        .testTarget(
            name: "CoreDomainTests",
            dependencies: ["CoreDomain", "CoreTesting"],
            swiftSettings: swiftSettings
        ),
        .testTarget(
            name: "CoreDatabaseTests",
            dependencies: [
                "CoreDatabase", "CoreDomain", "CoreSnapshot", "CoreTesting",
                .product(name: "GRDB", package: "GRDB.swift"),
            ],
            resources: [.copy("Fixtures")],
            swiftSettings: swiftSettings
        ),
        .testTarget(
            name: "CoreSnapshotTests",
            dependencies: ["CoreSnapshot", "CoreDomain", "CoreTesting"],
            resources: [.copy("Fixtures")],
            swiftSettings: swiftSettings
        ),
    ]
)
