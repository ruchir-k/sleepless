// swift-tools-version: 6.0
import PackageDescription

let package = Package(
    name: "Sleepless",
    platforms: [.macOS(.v13)],
    targets: [
        .target(name: "SleeplessCore", path: "Sources/SleeplessCore"),
        .executableTarget(
            name: "Sleepless",
            dependencies: ["SleeplessCore"],
            path: "Sources/Sleepless",
            linkerSettings: [
                .linkedFramework("IOKit"),
                .linkedFramework("ServiceManagement")
            ]
        ),
        .testTarget(name: "SleeplessCoreTests", dependencies: ["SleeplessCore"], path: "Tests/SleeplessCoreTests")
    ],
    swiftLanguageModes: [.v5]
)
