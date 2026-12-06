// swift-tools-version: 5.9
import PackageDescription

let package = Package(
    name: "ZiweiCore",
    platforms: [.macOS(.v13)],
    products: [
        .library(name: "ZiweiCore", targets: ["ZiweiCore"]),
        .executable(name: "ziwei-verify", targets: ["ZiweiVerify"])
    ],
    targets: [
        .target(name: "ZiweiCore"),
        .executableTarget(name: "ZiweiVerify", dependencies: ["ZiweiCore"]),
        .testTarget(name: "ZiweiCoreTests", dependencies: ["ZiweiCore"])
    ]
)
