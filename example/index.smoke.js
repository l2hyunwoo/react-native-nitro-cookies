// Smoke-mode entry: scripts/smoke.sh bundles this file via ENTRY_FILE (iOS Release, Android Debug).
// index.js and the playground stay unchanged.
import { AppRegistry } from "react-native";
import Smoke from "./src/smoke";
import { name as appName } from "./app.json";

AppRegistry.registerComponent(appName, () => Smoke);
