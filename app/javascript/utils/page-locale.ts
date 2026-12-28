export const DEFAULT_LOCALE = 'en'

const LOCALE_META = 'exercism-locale'

export function metaContent(name: string): string | null {
  if (typeof document === 'undefined') return null

  return (
    document.querySelector(`meta[name="${name}"]`)?.getAttribute('content') ||
    null
  )
}

export const metaLocale = (): string | null => metaContent(LOCALE_META)

// The server has no page to read, so ServerRender
// (inertia/server-render.tsx) sets the locale of each page as its render
// starts.
let serverLocale: string | null = null

export function setServerLocale(locale: string): void {
  serverLocale = locale
}

export const pageLocale = (): string =>
  serverLocale || metaLocale() || DEFAULT_LOCALE
