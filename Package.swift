// swift-tools-version: 6.0
import PackageDescription

let package = Package(
    name: "a11y-mcp",
    platforms: [.macOS(.v13)],
    products: [
        .executable(name: "a11y-mcp", targets: ["a11y-mcp"]),
        .library(name: "AXWrapper", targets: ["AXWrapper"]),
    ],
    dependencies: [
        .package(url: "https://github.com/modelcontextprotocol/swift-sdk.git", from: "0.10.0"),
    ],
    targets: [
        .target(
            name: "AXWrapper",
            linkerSettings: [
                .linkedFramework("ApplicationServices"),
            ]
        ),
        .executableTarget(
            name: "a11y-mcp",
            dependencies: [
                "AXWrapper",
                .product(name: "MCP", package: "swift-sdk"),
            ]
        ),
    ]
)
