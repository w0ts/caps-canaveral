// swift-tools-version:6.2
import PackageDescription

let package = Package(
    name: "CapsCanaveral",
    platforms: [.macOS(.v26)],
    targets: [
        // Pure logic: app index, matching, learned picks. No AppKit, fully unit-tested.
        .target(name: "CapsCanaveralCore"),
        // The menu bar app: Caps Lock remap, hotkeys, launcher panel.
        .executableTarget(
            name: "CapsCanaveral",
            dependencies: ["CapsCanaveralCore"],
            linkerSettings: [.linkedFramework("Carbon"), .linkedFramework("IOKit")]
        ),
        .testTarget(name: "CapsCanaveralCoreTests", dependencies: ["CapsCanaveralCore"]),
    ]
)
