// swift-tools-version:5.9
import PackageDescription

let package = Package(
    name: "AppTrace",
    platforms: [
        .iOS(.v16)
    ],
    products: [
        .library(
            name: "AppTrace",
            targets: ["AppTrace"]
        )
    ],
    targets: [
        .target(
            name: "AppTrace",
            path: "IOS/AppTrace/Sources/AppTrace"
        )
    ]
)
