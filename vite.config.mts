import { readFileSync } from "fs";
import { defineConfig } from "vite";
import RubyPlugin from "vite-plugin-ruby";
import react from "@vitejs/plugin-react";
import inertia from "@inertiajs/vite";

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
  ],
  // The SSR bundle runs in Node inside the web container. Bundling every
  // dependency into it means it needs no node_modules there. The dev server
  // loads dependencies from node_modules, because some of them are CommonJS.
  ssr: { noExternal: command === "build" ? true : undefined },
  define: {
    "process.env.SENTRY_DSN": JSON.stringify(env["sentry_js_dsn"] || ""),
    "process.env.WEBSITE_ASSETS_HOST": JSON.stringify(
      env["website_assets_host"] || ""
    ),
  },
}));
