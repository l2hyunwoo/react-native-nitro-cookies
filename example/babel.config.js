module.exports = {
  presets: ['module:@react-native/babel-preset'],
  // Nitro v1 specs decorate `declare class`; Babel 7 only needs to parse it, TS stripping removes it.
  parserOpts: { plugins: ['decorators'] },
  plugins: [
    [
      'module-resolver',
      {
        root: ['./'],
        extensions: [
          '.ios.js',
          '.android.js',
          '.js',
          '.ts',
          '.tsx',
          '.json'
        ],
        alias: {
          '@example': '../src',
        },
      },
    ],
  ],
};
