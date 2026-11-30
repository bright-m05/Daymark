// swift-tools-version: 6.0
import PackageDescription
let package = Package(
    name: "DaymarkCore",
    platforms: [.iOS("26.0"), .macOS(.v14)],
    products: [.library(name: "DaymarkCore", targets: ["DaymarkCore"])],
    targets: [.target(name: "DaymarkCore"), .testTarget(name: "DaymarkCoreTests", dependencies: ["DaymarkCore"])]
)
