// swift-tools-version: 6.1
import PackageDescription

// The tuner: feel and polish haptics inside your own app. It has no dependencies.
// A Release build of your app has its calls, and they do nothing.
let package = Package(
    name: "TuneHaptics",
    platforms: [.iOS(.v17)],
    products: [
        .library(name: "TuneHaptics", targets: ["TuneHaptics"])
    ],
    targets: [
        .target(name: "TuneHaptics"),
        .testTarget(name: "TuneHapticsTests", dependencies: ["TuneHaptics"])
    ]
)
