import type { i18n as I18n } from 'i18next'

// A render is synchronous, so no other render can change this before it ends.
export type ServerRenderState = { locale: string; pathname: string; i18n: I18n }

let state: ServerRenderState | null = null

export function setServerRenderState(newState: ServerRenderState): void {
  state = newState
}

export function serverRenderState(): ServerRenderState | null {
  return state
}
