#!/usr/bin/env node
const fs = require('fs')
const path = require('path')
const ImportGlobPlugin = require('esbuild-plugin-import-glob')

const watching = process.argv.includes('--watch')

// In watch mode, esbuild keeps every parsed file in memory, and by default
// Go lets its heap grow to about twice that before collecting, and the
// process can then climb past 1.6GB over a long session. This soft limit
// makes Go collect sooner once the heap nears it, without slowing rebuilds.
// A limit much below 1GB makes rebuilds far slower, because Go then collects
// almost constantly. The limit has to be set before esbuild starts its Go
// process.
if (watching) {
  process.env.GOMEMLIMIT ??= '1500MiB'
}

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
        ...(process.env.RAILS_ENV === 'test'
          ? ['./app/javascript/packs/test.tsx']
          : []),
      ],
      bundle: true,
      sourcemap: true,
      format: 'esm',
      // Propshaft takes a trailing -[0-9a-f]{7,} as a digest, so a chunk whose
      // hash is all digits (-67742272.js) would be served as a 404.
      chunkNames: '[name]-[hash]-chunk',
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
      metafile: watching,
    })
    .then(async (ctx) => {
      if (watching) {
        watch(ctx)
      } else {
        await ctx.rebuild()
        await ctx.dispose()
      }
    })
    .catch(() => process.exit(1))
}

// esbuild's own ctx.watch() polls every file in the build, including the
// ones in node_modules, and keeps a CPU core busy while idle. This watcher
// gets change events from the operating system instead, and asks esbuild to
// rebuild when one of the build's own files changes. It also rebuilds on any
// change under app/javascript, so that new files are picked up. Changes in
// node_modules need the watcher restarting, as after any package install.
function watch(ctx) {
  let inputs = new Set()
  const watchedRoots = new Set()
  let building = false
  let pending = false
  let timer

  const isSourceFile = (file) =>
    file.startsWith('app/javascript/') || inputs.has(file)

  const scheduleRebuild = () => {
    clearTimeout(timer)
    timer = setTimeout(rebuild, 50)
  }

  const watchRoot = (root) => {
    if (watchedRoots.has(root)) return
    watchedRoots.add(root)

    // The project root is watched on its own level only, for files such as
    // tailwind.config.js. Each top-level folder holding a source file is
    // watched recursively.
    const recursive = root !== '.'
    fs.watch(root, { recursive }, (_event, filename) => {
      if (!filename) return scheduleRebuild()

      const file = path.join(root, filename.toString())
      if (isSourceFile(file)) scheduleRebuild()
    })
  }

  const watchRootsOfInputs = () => {
    for (const file of inputs) {
      watchRoot(file.includes('/') ? file.split('/')[0] : '.')
    }
  }

  async function rebuild() {
    if (building) {
      pending = true
      return
    }

    building = true
    const startedAt = Date.now()
    try {
      const result = await ctx.rebuild()
      inputs = new Set(
        Object.keys(result.metafile.inputs).filter(
          (file) => !file.includes('node_modules/') && !file.includes(':')
        )
      )
      watchRootsOfInputs()
      console.log(`[watch] build finished in ${Date.now() - startedAt}ms`)
    } catch {
      // esbuild has already printed the errors. The next change will rebuild.
    }
    building = false

    if (pending) {
      pending = false
      rebuild()
    }
  }

  watchRoot('app')
  rebuild()
}

const intervalID = setInterval(() => {
  // Wait for the env config file to exist before building
  fs.access('app/javascript/.config/env.json', fs.constants.F_OK, (err) => {
    if (err) {
      return
    }

    clearInterval(intervalID)
    build()
  })
}, 100)
