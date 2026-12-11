// swift-tools-version: 6.0

import PackageDescription

// Layout follows the `xtool new` template:
//   - exactly ONE library product = the iOS app (xtool turns it into the .app bundle),
//   - xtool.yml next to this file describes the bundle (bundle ID, Info.plist, icon).
//
// The app is split into two targets:
//   - `NeumannCore` – pure Swift (no UI imports): data model, room catalogue, search.
//                     Can be built and unit-tested on Linux/macOS with `swift test`.
//   - `NeumannMap`  – the SwiftUI app itself (iOS only), depends on NeumannCore.
//
// SwiftUI does not exist on Linux, so a plain `swift test` there would fail while compiling
// the app target. Set NEUMANN_CORE_ONLY=1 to get a package that contains only the core
// library and its tests:
//
//     NEUMANN_CORE_ONLY=1 swift test
//
// xtool never sets that variable, so `xtool dev` always sees the full app.
let coreOnly = Context.environment["NEUMANN_CORE_ONLY"] == "1"

var products: [Product] = []
var targets: [Target] = [
    .target(
        name: "NeumannCore"
    ),
    .testTarget(
        name: "NeumannCoreTests",
        dependencies: ["NeumannCore"]
    ),
]

if !coreOnly {
    // An xtool project should contain exactly one library product,
    // representing the main app.
    products.append(
        .library(
            name: "NeumannMap",
            targets: ["NeumannMap"]
        )
    )
    targets.append(
        .target(
            name: "NeumannMap",
            dependencies: ["NeumannCore"],
            swiftSettings: [
                // The UI layer is compiled in Swift 5 language mode so that any strict-concurrency
                // diagnostics coming from future SDK annotation changes stay warnings rather than
                // hard errors. NeumannCore uses full Swift 6 mode.
                .swiftLanguageMode(.v5),
            ],
            linkerSettings: [
                // The Linux toolchain records the deployment target (17.0) as the SDK version.
                // iOS then treats the app as built with an old SDK and shows the pre-iOS 26
                // tab bar instead of the floating Liquid Glass one. State the real SDK here;
                // the minimum stays iOS 17.
                .unsafeFlags(["-Xlinker", "-platform_version", "-Xlinker", "ios",
                              "-Xlinker", "17.0", "-Xlinker", "27.1"]),
            ]
        )
    )
}

let package = Package(
    name: "NeumannMap",
    platforms: [
        .iOS(.v17),
        .macOS(.v14),
    ],
    products: products,
    targets: targets
)
