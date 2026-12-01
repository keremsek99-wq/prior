// swift-tools-version:5.9
import PackageDescription

let package = Package(
    name: "PriorCore",
    platforms: [.iOS(.v17), .macOS(.v13)],
    products: [
        .library(name: "PriorCore", targets: ["PriorCore"])
    ],
    targets: [
        .target(name: "PriorCore"),
        .testTarget(name: "PriorCoreTests", dependencies: ["PriorCore"])
    ]
)
