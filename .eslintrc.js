// Inertia is only for GET page visits, so these rules reject its ways of making
// a write: router.post and its siblings, a non-GET method on a visit or a Link,
// useForm and Form. A write is a call to the API instead.
const INERTIA_WRITES_MESSAGE =
  "Inertia is for GET page visits only. Writes always go to the API, so use the site's own API helpers (fetchJSON, or the React Query mutation helpers). See the comment in app/javascript/entrypoints/inertia.tsx."

module.exports = {
  // Stop ESLint merging in any config from the folders above. A git worktree
  // inside the main checkout (such as .claude/worktrees/*) would otherwise
  // load both copies of this file and fail on the duplicate plugins.
  root: true,
  env: {
    browser: true,
    es2021: true,
  },
  extends: [
    'eslint:recommended',
    'plugin:react/recommended',
    'plugin:react-hooks/recommended',
    'plugin:@typescript-eslint/eslint-recommended',
    'plugin:@typescript-eslint/recommended',
    'prettier',
    'prettier/@typescript-eslint',
  ],
  parser: '@typescript-eslint/parser',
  parserOptions: {
    ecmaFeatures: {
      jsx: true,
    },
    ecmaVersion: 12,
    sourceType: 'module',
  },
  plugins: ['jest', 'react', '@typescript-eslint', 'testing-library'],
  rules: {
    // Empty callbacks are deliberate no-ops (default context values,
    // swallowed promise rejections), not unfinished code.
    '@typescript-eslint/no-empty-function': 'off',
    // We can't run tsc to prove an @ts-expect-error still has an error to
    // expect, so @ts-ignore stays allowed as long as it says why.
    '@typescript-eslint/ban-ts-comment': [
      'error',
      { 'ts-ignore': 'allow-with-description' },
    ],
    'no-restricted-imports': [
      'error',
      ...['@inertiajs/react', '@inertiajs/core'].map((name) => ({
        name,
        importNames: ['useForm', 'Form'],
        message: INERTIA_WRITES_MESSAGE,
      })),
    ],
    'no-restricted-properties': [
      'error',
      ...['post', 'put', 'patch', 'delete'].map((property) => ({
        object: 'router',
        property,
        message: INERTIA_WRITES_MESSAGE,
      })),
    ],
    'no-restricted-syntax': [
      'error',
      {
        selector:
          "CallExpression[callee.object.name='router'][callee.property.name=/^(visit|reload)$/] > ObjectExpression > Property[key.name='method'][value.type='Literal']:not([value.value=/^get$/i])",
        message: INERTIA_WRITES_MESSAGE,
      },
      {
        selector:
          "JSXOpeningElement[name.name='Link'] > JSXAttribute[name.name='method']:not([value.value=/^get$/i])",
        message: INERTIA_WRITES_MESSAGE,
      },
      {
        selector:
          "JSXOpeningElement[name.name='Link'] > JSXAttribute[name.name='prefetch']",
        message:
          'Link prefetching is deliberately off. Every prefetched visit counts toward the 60-requests-a-minute-per-user limit in UserRateLimitConcern, so turning it on needs a decision. See the comment in app/javascript/entrypoints/inertia.tsx.',
      },
    ],
  },
  settings: {
    react: {
      version: 'detect',
    },
  },
  ignorePatterns: ['**/*.config.js', '.eslintrc.js'],
  overrides: [
    {
      files: ['*.ts', '*.tsx'],
      rules: {
        'react/prop-types': 'off',
        'no-console': ['warn'],
        'react/display-name': 'off',
        // TypeScript already reports undefined names, and this rule doesn't
        // understand types or globals declared in .d.ts files.
        'no-undef': 'off',
      },
    },
    {
      // Build scripts, mocks and test setup run in Node, not the browser.
      files: [
        'app/javascript/esbuild.js',
        'app/javascript/i18n/**/*.js',
        'app/javascript/__mocks__/*.js',
        'test/javascript/**/*.js',
        'test/javascript/**/*.jsx',
      ],
      env: {
        node: true,
        jest: true,
      },
      rules: {
        '@typescript-eslint/no-var-requires': 'off',
      },
    },
    {
      // Jest and testing-library rules only make sense for tests. On app
      // code they misfire, e.g. on the bootcamp test runner's own describe().
      files: ['test/javascript/**'],
      extends: ['plugin:jest/recommended', 'plugin:testing-library/react'],
    },
    {
      files: ['*.test.ts', '*.test.tsx'],
      rules: {
        '@typescript-eslint/no-unused-vars': 'off',
        'testing-library/no-node-access': [
          'error',
          { allowContainerFirstChild: true },
        ],
      },
    },
    {
      files: ['*.test.tsx'],
      rules: {
        'jest/expect-expect': 'off', // testing-library's getBy___ queries are in themselves assertions
      },
    },
  ],
}
