// swift-tools-version:6.2
import PackageDescription

let package = Package(
  name: "Blog",
  platforms: [.macOS(.v13)],
  products: [.executable(name: "blog", targets: ["Blog"])],
  dependencies: [
    .package(url: "https://github.com/swiftlang/swift-markdown.git", from: "0.9.0"),
    .package(url: "https://github.com/apple/swift-argument-parser.git", from: "1.8.2"),
  ],
  targets: [
    .target(
      name: "SiteCore", dependencies: [.product(name: "Markdown", package: "swift-markdown")]),
    .executableTarget(
      name: "Blog",
      dependencies: [
        "SiteCore", .product(name: "ArgumentParser", package: "swift-argument-parser"),
      ]),
    .testTarget(name: "SiteCoreTests", dependencies: ["SiteCore", "Blog"]),
  ]
)
