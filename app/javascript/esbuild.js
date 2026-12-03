#!/usr/bin/env node
const fs = require('fs')
const ImportGlobPlugin = require('esbuild-plugin-import-glob')

function build() {
  const env = require('./.config/env.json')
  const esbuild = require('esbuild')
  esbuild
    .context({
      entryPoints: [
        './app/javascript/packs/application.tsx',
        './app/javascript/packs/core.tsx',
        './app/javascript/packs/internal.tsx',
        './app/javascript/packs/landing.tsx',
        './app/javascript/packs/bootcamp-js.tsx',
        ...(process.env.RAILS_ENV === 'test'
          ? ['./app/javascript/packs/test.tsx']
          : []),
      ],
      bundle: true,
      sourcemap: true,
      format: 'esm',
      // chunkNames: '[name]-[hash]-1',
      splitting: true,
      minify: process.env.NODE_ENV === 'production',
      outdir: '.built-assets',
      tsconfig: './tsconfig.json',
      target: 'es2022',
      define: {
        // global: 'window',
        'process.env.SENTRY_DSN': `"${env['sentry_js_dsn'] || ''}"`,

        // The || '' part is needed to prevent the value being injected
        // into the code being the literal "null"
        'process.env.WEBSITE_ASSETS_HOST': `"${
          env['website_assets_host'] || ''
        }"`,
      },
      plugins: [ImportGlobPlugin.default()],
    })
    .then(async (ctx) => {
      if (process.argv.includes('--watch')) {
        await ctx.watch()
      } else {
        await ctx.rebuild()
        await ctx.dispose()
      }
    })
    .catch(() => process.exit(1))
}

const intervalID = setInterval(() => {
  // Wait for the env config file to exists before building
  fs.access('app/javascript/.config/env.json', fs.constants.F_OK, (err) => {
    if (err) {
      return
    }

    clearInterval(intervalID)
    build()
  })
}, 100)
