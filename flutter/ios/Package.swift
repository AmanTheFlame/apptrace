// swift-tools-version:5.9
import PackageDescription

let package = Package(
    name: "apptrace",
    platforms: [
        .iOS(.v16)
    ],
    products: [
        .library(
            name: "apptrace",
            targets: ["apptrace"]
        )
    ],
    targets: [
        .target(
            name: "apptrace",
            path: "Classes"
        )
    ]
)
