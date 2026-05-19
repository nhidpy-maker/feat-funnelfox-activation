// swift-tools-version: 5.10
import PackageDescription

let package = Package(
    name: "AperoServiceKitSwift",
    platforms: [
        .iOS(.v16),
        .macOS(.v13)
    ],
    products: [
        .library(
            name: "AperoServiceKitSwift",
            targets: ["AperoServiceKitSwift"]
        )
    ],
    targets: [
        .target(
            name: "AperoServiceKitSwift",
            path: "Sources/AperoServiceKitSwift"
        ),
        .testTarget(
            name: "AperoServiceKitSwiftTests",
            dependencies: ["AperoServiceKitSwift"],
            path: "Tests/AperoServiceKitSwiftTests"
        )
    ]
)
