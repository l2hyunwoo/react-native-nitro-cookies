// swift-tools-version: 6.2

import PackageDescription

// Stands in for React Native's prebuilt package: Nitro's core and the generated code use only JSI.
let package = Package(
  name: "ReactNative",
  products: ["ReactHeaders", "ReactNativeHeaders", "ReactNativeDependenciesHeaders"].map {
    .library(name: $0, targets: ["JSI"])
  },
  targets: [.target(name: "JSI")],
  cxxLanguageStandard: .cxx20
)
