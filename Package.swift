// swift-tools-version:5.9
// Only for running the rule tests on Linux: `swift test`. The app itself is built from Dashpane.xcodeproj.
import PackageDescription

let package = Package(name: "Dashpane", targets: [
    .target(name: "Dashpane", path: "Shared", exclude: ["Fonts"], sources: ["Model.swift"]),
    .testTarget(name: "DashpaneTests", dependencies: ["Dashpane"], path: "Tests", sources: ["RulesTests.swift"]),
])
