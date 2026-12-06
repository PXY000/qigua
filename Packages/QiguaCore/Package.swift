// swift-tools-version: 5.9
import PackageDescription

let package = Package(
    name: "QiguaCore",
    platforms: [.macOS(.v13), .iOS(.v16)],
    products: [
        .library(name: "QiguaCore", targets: ["QiguaCore"]),
        .executable(name: "qigua-verify", targets: ["QiguaVerify"])
    ],
    dependencies: [
        .package(path: "../LifaCore")
    ],
    targets: [
        .target(name: "QiguaCore", dependencies: ["LifaCore"]),
        .executableTarget(name: "QiguaVerify", dependencies: ["QiguaCore", "LifaCore"]),
        .testTarget(name: "QiguaCoreTests", dependencies: ["QiguaCore", "LifaCore"])
    ]
)
