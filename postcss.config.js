// Jiki's editor puts its stylesheets in cascade layers, which Tailwind refuses
// without its own directives, so the editor's stylesheets skip Tailwind.
const tailwindOutsideJiki = {
  postcssPlugin: 'tailwindcss-outside-jiki',
  plugins: require('tailwindcss')().plugins.map(
    (plugin) => (root, result) =>
      result.opts.from?.includes('/app/javascript/jiki/')
        ? undefined
        : plugin(root, result)
  ),
}

module.exports = {
  plugins: [
    require('postcss-import'),
    require('tailwindcss/nesting'),
    tailwindOutsideJiki,
    require('postcss-hexrgba'),
    require('autoprefixer'),
    require('postcss-flexbugs-fixes'),
    require('@sector-labs/postcss-inline-class')(),
    process.env.NODE_ENV === 'production'
      ? require('cssnano')({
          preset: 'default',
        })
      : null,
  ],
}
