// swift-tools-version:5.9
import PackageDescription

let package = Package(
    name: "Barrinha",
    platforms: [.macOS(.v14)],
    targets: [
        .target(name: "BarrinhaCore"),
        .executableTarget(name: "Barrinha", dependencies: ["BarrinhaCore"]),
        .testTarget(name: "BarrinhaCoreTests", dependencies: ["BarrinhaCore"]),
    ]
)
