// swift-tools-version: 6.2
// The swift-tools-version declares the minimum version of Swift required to build this package.

import PackageDescription
import CompilerPluginSupport

let package = Package(
    name: "pyan-architecture",
	platforms: [
		.iOS(.v18),
		.macOS(.v15),
		.macCatalyst(.v18),
		.tvOS(.v18),
		.watchOS(.v11),
		.visionOS(.v2)
	],
    products: [
        .library(
            name: "PyanArchitecture",
            targets: ["PyanArchitecture"]
        ),
		.library(
			name: "PyanArchitectureTestSupport",
			targets: ["PyanArchitectureTestSupport"]
		),
		.library(
			name: "PyanArchitectureSample",
			targets: ["PyanArchitectureSample"]
		)
    ],
	dependencies: [
		.package(url: "https://github.com/percypyan/pyan-inject.git", .upToNextMinor(from: "0.4.0")),
		.package(url: "https://github.com/percypyan/pyan-router.git", .upToNextMinor(from: "0.9.0")),
		.package(url: "https://github.com/percypyan/pyan-logging.git", .upToNextMinor(from: "0.5.2")),
		.package(url: "https://github.com/percypyan/pyan-feature-switcher.git", .upToNextMinor(from: "0.4.2")),
		.package(url: "https://github.com/percypyan/pyan-testing.git", .upToNextMinor(from: "0.3.0")),
		.package(url: "https://github.com/swiftlang/swift-syntax.git", from: "602.0.0"),
	],
    targets: [
		.macro(
			name: "PyanArchitectureMacros",
			dependencies: [
				.product(name: "SwiftSyntaxMacros", package: "swift-syntax"),
				.product(name: "SwiftCompilerPlugin", package: "swift-syntax"),
			]
		),
        .target(
            name: "PyanArchitecture",
			dependencies: [
				.product(name: "PyanInject", package: "pyan-inject"),
				.product(name: "PyanRouter", package: "pyan-router"),
				.product(name: "PyanLogging", package: "pyan-logging"),
				.product(name: "PyanFeatureSwitcher", package: "pyan-feature-switcher"),
				.product(name: "PyanMocking", package: "pyan-testing"),
				"PyanArchitectureMacros",
			]
        ),
		.target(
			name: "PyanArchitectureTestSupport",
			dependencies: [
				"PyanArchitecture",
				.product(name: "PyanRouterTestSupport", package: "pyan-router"),
				.product(name: "PyanLoggingTestSupport", package: "pyan-logging"),
			]
		),
        .testTarget(
            name: "PyanArchitectureTests",
            dependencies: [
				"PyanArchitecture",
				"PyanArchitectureTestSupport",
				"PyanArchitectureMacros",
				.product(name: "SwiftSyntaxMacrosGenericTestSupport", package: "swift-syntax"),
			]
        ),
		.target(
			name: "PyanArchitectureSample",
			dependencies: ["PyanArchitecture"]
		)
    ]
)
