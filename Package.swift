// swift-tools-version: 6.4
import PackageDescription

let package = Package(
    name: "rational",
    platforms: [.macOS(.v27), .iOS(.v27), .tvOS(.v27), .watchOS(.v27), .visionOS(.v27)],
    products: [
        .library(name: "Rational", targets: ["Rational"])
    ],
    dependencies: [
        .package(url: "https://github.com/rule-codes/integer", branch: "main"),
        .package(url: "https://github.com/rule-codes/tagged", branch: "main"),
        .package(url: "https://github.com/rule-codes/property", branch: "main"),
        .package(url: "https://github.com/rule-codes/addition", branch: "main"),
        .package(url: "https://github.com/rule-codes/subtraction", branch: "main"),
        .package(url: "https://github.com/rule-codes/multiplication", branch: "main"),
        .package(url: "https://github.com/rule-codes/division", branch: "main"),
        .package(url: "https://github.com/rule-codes/magnitude", branch: "main"),
        .package(url: "https://github.com/rule-codes/polarity", branch: "main"),
    ],
    targets: [
        .target(
            name: "Rational",
            dependencies: [
                .product(name: "Integer", package: "integer"),
                .product(name: "Tagged", package: "tagged"),
                .product(name: "Property", package: "property"),
                .product(name: "Addition", package: "addition"),
                .product(name: "Subtraction", package: "subtraction"),
                .product(name: "Multiplication", package: "multiplication"),
                .product(name: "Division", package: "division"),
                .product(name: "Magnitude", package: "magnitude"),
                .product(name: "Polarity", package: "polarity"),
            ],
            path: "Sources/Rational"
        ),
        .testTarget(
            name: "Rational Tests",
            dependencies: [
                .target(name: "Rational"),
                .product(name: "Integer", package: "integer"),
                .product(name: "Tagged", package: "tagged"),
                .product(name: "Property", package: "property"),
                .product(name: "Addition", package: "addition"),
                .product(name: "Subtraction", package: "subtraction"),
                .product(name: "Multiplication", package: "multiplication"),
                .product(name: "Division", package: "division"),
                .product(name: "Magnitude", package: "magnitude"),
                .product(name: "Polarity", package: "polarity"),
            ],
            path: "Tests/Rational Tests"
        ),
    ],
    swiftLanguageModes: [.v6]
)

for target in package.targets where ![.system, .binary, .plugin, .macro].contains(target.type) {
    target.swiftSettings =
        (target.swiftSettings ?? []) + [
            .strictMemorySafety(),
            .enableUpcomingFeature("ExistentialAny"),
            .enableUpcomingFeature("InternalImportsByDefault"),
            .enableUpcomingFeature("MemberImportVisibility"),
            .enableUpcomingFeature("NonisolatedNonsendingByDefault"),
            .enableUpcomingFeature("InferIsolatedConformances"),
            .enableExperimentalFeature("Lifetimes"),
            .treatAllWarnings(as: .error),
        ]
}
