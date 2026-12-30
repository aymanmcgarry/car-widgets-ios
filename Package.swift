// swift-tools-version:5.9
// Only for running the rule tests on Linux: `swift test`. The app itself is built from Carglance.xcodeproj.
import PackageDescription

let package = Package(name: "Carglance", targets: [
    .target(name: "Carglance", path: "Shared", exclude: ["Fonts", "Localizable.xcstrings"], sources: ["Model.swift"]),
    .testTarget(name: "CarglanceTests", dependencies: ["Carglance"], path: "Tests", sources: ["RulesTests.swift"]),
])
