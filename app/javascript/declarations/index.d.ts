declare module 'reconnecting-websocket' {
  interface ReconnectingWebsocket extends WebSocket {
    [key: string]: any
    // eslint-disable-next-line @typescript-eslint/no-misused-new
    new (
      url: string | (() => string),
      protocols?: string | Array<string>,
      options?: {
        maxReconnectionDelay?: number
        minReconnectionDelay?: number
        reconnectionDelayGrowFactor?: number
        connectionTimeout?: number
        maxRetries?: number
        debug?: boolean
      }
    ): ReconnectingWebsocket

    close(
      code?: number,
      reason?: string,
      options?: {
        keepClosed?: boolean
        fastClosed?: boolean
        delay?: number
      }
    ): void
  }

  const ReconnectingWebsocket: ReconnectingWebsocket
  export = ReconnectingWebsocket
}

// Vite sets import.meta.env in the Inertia bundles. SSR is true in the bundle
// for the SSR server and false in the browser's, and Vite drops any branch
// that can't run in a bundle.
interface ImportMeta {
  readonly env: { readonly SSR: boolean }
}

interface Window {
  turboLoaded: boolean
}

declare module '@exercism/twine2-story-format/src/story' {
  export default class Story {
    constructor(params: any)
    startPassage: number
    passage: (idOrName: number | string) => unknown
    start: (params: any) => any
  }
}

declare module 'highlightjs-sap-abap' {
  import { LanguageFn } from 'highlight.js'
  const setup: LanguageFn

  export default setup
}

declare module 'highlightjs-bqn' {
  import { LanguageFn } from 'highlight.js'
  const setup: LanguageFn

  export default setup
}

declare module 'highlightjs-zig' {
  import { LanguageFn } from 'highlight.js'
  const setup: LanguageFn

  export default setup
}

declare module 'highlightjs-lean' {
  import { LanguageFn } from 'highlight.js'
  const setup: LanguageFn

  export default setup
}

declare module '@gleam-lang/highlight.js-gleam' {
  import { LanguageFn } from 'highlight.js'
  const setup: LanguageFn

  export default setup
}

declare module '@ballerina/highlightjs-ballerina' {
  import { LanguageFn } from 'highlight.js'
  const setup: LanguageFn

  export default setup
}

declare module 'highlightjs-redbol' {
  import { LanguageFn } from 'highlight.js'
  const setup: LanguageFn

  export default setup
}

declare module 'highlightjs-chapel' {
  import { LanguageFn } from 'highlight.js'
  const setup: LanguageFn

  export default setup
}

declare module '@exercism/highlightjs-gdscript' {
  import { LanguageFn } from 'highlight.js'
  const setup: LanguageFn

  export default setup
}

declare module 'highlightjs-jq' {
  import { LanguageFn } from 'highlight.js'
  const setup: LanguageFn

  export default setup
}

// CSS modules, which Vite builds for Inertia pages. Each class name maps to
// the scoped name Vite gives it.
declare module '*.module.css' {
  const classes: { readonly [className: string]: string }
  export default classes
}

// Stylesheets imported for their side effects, which esbuild bundles
declare module '*.css'

// Written by lib/generate_js_config.rb when the app boots, so it isn't
// committed and may be missing when tsc runs
declare module '*/.config/manifest.json' {
  const manifest: Record<string, string>
  export default manifest
}
