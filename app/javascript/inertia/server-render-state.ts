import type { i18n as I18n } from 'i18next'

// What the server is rendering, which the browser would read from the page's
// meta tags and window.location. ServerRender (inertia/server-render.tsx) sets
// it as each render starts. A render is synchronous, so it holds until the
// render ends. In the browser it is never set.
export type ServerRenderState = { locale: string; pathname: string; i18n: I18n }

let state: ServerRenderState | null = null

export function setServerRenderState(newState: ServerRenderState): void {
  state = newState
}

export function serverRenderState(): ServerRenderState | null {
  return state
}
