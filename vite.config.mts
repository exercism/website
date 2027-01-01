import { readFileSync } from "fs";
import { defineConfig } from "vite";
import RubyPlugin from "vite-plugin-ruby";
import react from "@vitejs/plugin-react";
import inertia from "@inertiajs/vite";
import svgr from "vite-plugin-svgr";

// bin/monitor-manifest writes this file. esbuild.js reads the same file, so
// both builds put the same values into the code.
const env = JSON.parse(
  readFileSync(
    new URL("./app/javascript/.config/env.json", import.meta.url),
    "utf8"
  )
);

export default defineConfig(({ command }) => ({
  plugins: [
    RubyPlugin(),
    react(),
    inertia({ ssr: { entry: "entrypoints/inertia.tsx" } }),
    // Jiki's editor imports its icons as React components, as Jiki's own build does.
    svgr({ include: "**/app/javascript/jiki/icons/*.svg" }),
  ],
  // The SSR bundle runs in Node inside the web container. Bundling every
  // dependency into it means it needs no node_modules there. The dev server
  // loads dependencies from node_modules, because some of them are CommonJS.
  // Node can't take named imports such as `import { camelizeKeys } from "humps"`
  // from humps, which is UMD, so the dev server pre-bundles it into ESM.
  ssr:
    command === "build"
      ? { noExternal: true }
      : { noExternal: ["humps"], optimizeDeps: { include: ["humps"] } },
  // The dev server bundles the dependencies from node_modules when it starts,
  // after scanning these files for imports. The entrypoint loads its pages
  // through a glob added by the Inertia plugin, and the scan can't see it, so
  // the pages are listed here too. Without them, the dev server finds the
  // editor's dependencies (CodeMirror and its languages) only when the browser
  // asks for them, and bundles everything again. A page that already has
  // CodeMirror from the first bundle can then get modules from the second,
  // with a second copy of @codemirror/state, and the editor will crash.
  optimizeDeps: { entries: ["entrypoints/**/*", "pages/**/*.tsx"] },
  // The dev server listens on localhost, which Node can bind to IPv6 only, and
  // local.exercism.io resolves to 127.0.0.1. If the browser's HMR websocket
  // used the page's host, it couldn't connect, and Vite couldn't tell the page
  // to reload. Vite also accepts the websocket's localhost Host header without
  // an allowedHosts entry.
  server: { ws: { host: "localhost" } },
  define: {
    "process.env.SENTRY_DSN": JSON.stringify(env["sentry_js_dsn"] || ""),
    "process.env.WEBSITE_ASSETS_HOST": JSON.stringify(
      env["website_assets_host"] || ""
    ),
  },
}));
