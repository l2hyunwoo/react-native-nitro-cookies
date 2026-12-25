
// Appended to the Package.swift of react-native-nitro-modules: drops the only target that needs React Native itself.
package.targets.removeAll { $0.name == "NitroModulesReactNative" }
package.products = [.library(name: "NitroModules", targets: package.targets.map(\.name))]
package.dependencies.removeAll {
  if case .fileSystem(name: "React-GeneratedCode", path: _) = $0.kind { true } else { false }
}
