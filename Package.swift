// swift-tools-version:6.2
import PackageDescription

let package = Package(
    name: "CapsCanaveral",
    platforms: [.macOS(.v26)],
    // "Update to …" and its installer, shared by the w0ts Mac apps.
    dependencies: [.package(url: "https://github.com/w0ts/mac-app-kit", exact: "1.0.1")],
    targets: [
        // Pure logic: app index, matching, learned picks. No AppKit, fully unit-tested.
        .target(name: "CapsCanaveralCore"),
        // The menu bar app: Caps Lock remap, hotkeys, launcher panel.
        .executableTarget(
            name: "CapsCanaveral",
            dependencies: ["CapsCanaveralCore", .product(name: "AppUpdater", package: "mac-app-kit")],
            linkerSettings: [.linkedFramework("Carbon"), .linkedFramework("IOKit")]
        ),
        .testTarget(name: "CapsCanaveralCoreTests", dependencies: ["CapsCanaveralCore"]),
    ]
)
