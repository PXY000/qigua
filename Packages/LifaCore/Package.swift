// swift-tools-version: 5.9
import PackageDescription

let package = Package(
    name: "LifaCore",
    platforms: [.macOS(.v13), .iOS(.v16)],
    products: [
        .library(name: "LifaCore", targets: ["LifaCore"]),
        .executable(name: "lifa-verify", targets: ["LifaVerify"])
    ],
    targets: [
        .target(name: "LifaCore"),
        .executableTarget(name: "LifaVerify", dependencies: ["LifaCore"]),
        .testTarget(name: "LifaCoreTests", dependencies: ["LifaCore"])
    ]
)
