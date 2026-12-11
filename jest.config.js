/** @type {import('@jest/types').Config.InitialOptions} */
const config = {
  roots: ['test/javascript'],
  setupFilesAfterEnv: ['./test/javascript/setupTests.js'],
  transform: {
    '^.+\\.[t|j]sx?$': 'babel-jest',
  },
  // Packages listed here ship ESM, so Babel transforms them. pnpm keeps each
  // package at node_modules/.pnpm/<name>@<version>/node_modules/<name>, so
  // `\.pnpm/` is skipped here and the pattern applies to the inner path.
  transformIgnorePatterns: [
    'node_modules/(?!(\\.pnpm/|highlightjs-(bqn|zig|chapel|jq|cobol|rescript)|@ballerina/highlightjs-ballerina|@exercism/highlightjs-(arturo|futhark|uiua|pyret|odin|sqlite|euphoria|factor|8th|roc|yamlscript|raku|cairo|v|purescript|unison|idris|cfml|racket|lfe|j|dyalog-apl))|@exercism/javascript-browser-test-runner|@exercism/(codemirror-lang|lezer)-zig|@marijn/find-cluster-break|@replit/codemirror-vim-core|uuid/)',
  ],
  moduleNameMapper: {
    '^[./a-zA-Z0-9$_-]+\\.svg$':
      '<rootDir>/app/javascript/images/GlobalImageStub.js',
    'manifest.json$': '<rootDir>/app/javascript/__mocks__/fileMock.js',
    '^@mux/mux-player-react$':
      '<rootDir>/app/javascript/__mocks__/muxPlayerMock.tsx',
    '@/(.*)': '<rootDir>/app/javascript/$1',
    '\\.(css)$': 'identity-obj-proxy',
  },
  testEnvironment: 'jsdom',
}

module.exports = config
