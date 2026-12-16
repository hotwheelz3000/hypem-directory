// swift-tools-version: 6.0

import PackageDescription

let package = Package(
    name: "BlogDirectory",
    platforms: [.iOS(.v17)],
    products: [
        // An xtool project has exactly one library product: the app.
        .library(name: "BlogDirectory", targets: ["BlogDirectory"])
    ],
    targets: [
        .target(name: "BlogDirectory")
    ]
)
