module.exports = {
  preset: "@react-native/jest-preset",
  moduleNameMapper: {
    "^@nitro-cookies/react-native$": "<rootDir>/../packages/react-native/src/index.ts",
  },
  testMatch: ["**/src/__tests__/**/*.test.ts"],
};
