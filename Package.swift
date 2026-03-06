// swift-tools-version:5.9
import PackageDescription

let package = Package(
    name: "SwiftUIStatePatterns",
    platforms: [
        .iOS(.v17),
        .macOS(.v14)
    ],
    products: [
        .library(
            name: "SwiftUIStatePatterns",
            targets: ["SwiftUIStatePatterns"]
        )
    ],
    targets: [
        .target(
            name: "SwiftUIStatePatterns",
            path: "Sources/SwiftUIStatePatterns"
        )
    ]
)
