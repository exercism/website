import type { i18n as I18n } from 'i18next'

// Hold the render's locale, path and i18n instance for code outside React.
// A render is synchronous, so no other render can change them before it ends.
export type ServerRenderState = { locale: string; pathname: string; i18n: I18n }

let state: ServerRenderState | null = null

export function setServerRenderState(newState: ServerRenderState): void {
  state = newState
}

export function serverRenderState(): ServerRenderState | null {
  return state
}
