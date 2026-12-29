// swift-tools-version: 6.0
import PackageDescription

let package = Package(
    name: "DefaultEditor",
    platforms: [.macOS(.v14)],
    targets: [
        .target(name: "EditorCore"),
        .executableTarget(name: "DefaultEditor", dependencies: ["EditorCore"]),
        .testTarget(name: "DefaultEditorTests", dependencies: ["EditorCore", "DefaultEditor"])
    ]
)
