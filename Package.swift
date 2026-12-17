// swift-tools-version: 6.1

import PackageDescription

#if os(macOS)
    let macProducts: [Product] = [
        .library(
            name: "MarkdownPDFMac",
            targets: ["MarkdownPDFMac"],
        ),
    ]

    let macTargets: [Target] = [
        .target(
            name: "MarkdownPDFMac",
            dependencies: ["MarkdownPDF", "MarkdownPDFNamespace"],
        ),
    ]

    let macTestDependencies: [Target.Dependency] = ["MarkdownPDFMac"]
#else
    let macProducts: [Product] = []
    let macTargets: [Target] = []
    let macTestDependencies: [Target.Dependency] = []
#endif

let package = Package(
    name: "MarkdownPDF",
    platforms: [
        .macOS(.v13),
    ],
    products: [
        .library(
            name: "MarkdownPDF",
            targets: ["MarkdownPDF"],
        ),
        .library(
            name: "MarkdownPDFCode",
            targets: ["MarkdownPDFCode"],
        ),
        .library(
            name: "MarkdownPDFLinux",
            targets: ["MarkdownPDFLinux"],
        ),
        .library(
            name: "MarkdownPDFResume",
            targets: ["MarkdownPDFResume"],
        ),
    ] + macProducts,
    dependencies: [
        .package(url: "https://github.com/apple/swift-docc-plugin", from: "1.4.3"),
        .package(url: "https://codeberg.org/MarkdownPdfHQ/MathTypeset.git", branch: "main"),
        .package(url: "https://codeberg.org/MarkdownPDFHQ/ExtendedMarkdown.git", branch: "main"),
    ],
    targets: [
        .target(
            name: "MarkdownPDFNamespace",
        ),
        .target(
            name: "MarkdownPDFCode",
            dependencies: ["MarkdownPDFNamespace"],
        ),
        .target(
            name: "MarkdownPDF",
            dependencies: [
                "MarkdownPDFCode",
                "MarkdownPDFNamespace",
                .product(name: "MathTypeset", package: "MathTypeset"),
                .product(name: "ExtendedMarkdown", package: "ExtendedMarkdown"),
            ],
            resources: [.copy("Fonts")],
        ),
        .target(
            name: "MarkdownPDFDocumentation",
        ),
        .target(
            name: "MarkdownPDFLinux",
            dependencies: ["MarkdownPDF", "MarkdownPDFNamespace"],
        ),
        .target(
            name: "MarkdownPDFResume",
            dependencies: ["MarkdownPDF", "MarkdownPDFNamespace"],
        ),
        .testTarget(
            name: "MarkdownPDFTests",
            dependencies: [
                "MarkdownPDF",
                "MarkdownPDFCode",
                "MarkdownPDFLinux",
                .product(name: "MathTypeset", package: "MathTypeset"),
            ] + macTestDependencies,
            exclude: ["Fixtures", "Unicode"],
        ),
        .testTarget(
            name: "MarkdownPDFResumeTests",
            dependencies: ["MarkdownPDF", "MarkdownPDFResume"],
            exclude: ["Fixtures"],
        ),
    ] + macTargets,
)
