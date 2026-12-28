import i18n, { type i18n as I18n } from 'i18next'
import { initReactI18next } from 'react-i18next'
import * as Sentry from '@sentry/react'

import en from './en'
import { DEFAULT_LOCALE, metaContent, pageLocale } from '@/utils/page-locale'

const CATALOG_META = 'exercism-i18n-catalog'

export type Catalog = Record<string, Record<string, unknown>>

const loadedCatalogs = new Map<string, string>()
const reported = new Set<string>()
let queue: Promise<void> = Promise.resolve()

export { pageLocale }
const pageCatalogUrl = (): string | null => metaContent(CATALOG_META)

// Proxies such as Google Translate (*.translate.goog) serve copies of our pages
// from their own hosts, where the catalog often fails to load. Every key on the
// page then looks missing, so reports from those hosts say nothing about our
// translations.
function servedOffSite(): boolean {
  return (
    process.env.NODE_ENV === 'production' &&
    window.location.hostname !== 'exercism.org'
  )
}

function report(locale: string, key: string): void {
  // The browser reports the same keys when it renders the page
  if (typeof window === 'undefined') return
  if (servedOffSite()) return

  // If the locale's catalog failed to load, every key will look missing, and
  // those reports say nothing about our translations. loadCatalog reports the
  // failure itself.
  if (locale !== DEFAULT_LOCALE && !loadedCatalogs.has(locale)) return

  const id = `${locale}:${key}`
  if (reported.has(id)) return
  reported.add(id)

  Sentry.captureMessage(`Missing ${locale} translation: ${key}`, {
    level: 'warning',
    tags: { locale },
    fingerprint: ['i18n-missing', locale, key],
  })
}

if (!i18n.isInitialized) {
  i18n.use(initReactI18next).init({
    fallbackLng: false,
    lng: pageLocale(),
    debug: process.env.NODE_ENV === 'development',
    interpolation: {
      escapeValue: false,
    },
    resources: {
      en,
    },
    saveMissing: true,
    missingKeyHandler: (_lngs, ns, key) =>
      report(i18n.language, `${ns}:${key}`),
  })
}

async function loadCatalog(locale: string, url: string): Promise<void> {
  try {
    const response = await fetch(url)
    if (!response.ok) throw new Error(`${response.status} for ${url}`)

    const catalog: Catalog = await response.json()

    // addResourceBundle merges, so keys removed upstream would live on without this
    Object.keys(i18n.getDataByLanguage(locale) || {}).forEach((ns) =>
      i18n.removeResourceBundle(locale, ns)
    )
    Object.entries(catalog).forEach(([ns, resources]) =>
      i18n.addResourceBundle(locale, ns, resources)
    )
    loadedCatalogs.set(locale, url)
  } catch (e) {
    Sentry.captureException(e)
  }
}

export function localeIsReady(): boolean {
  const locale = pageLocale()
  if (i18n.language !== locale) return false
  if (locale === DEFAULT_LOCALE) return true

  const url = pageCatalogUrl()
  return !url || loadedCatalogs.get(locale) === url
}

// Turbo keeps this module alive between pages, so the language can change under it
export function ensureLocale(): Promise<void> {
  queue = queue.then(async () => {
    if (localeIsReady()) return

    const locale = pageLocale()
    const url = pageCatalogUrl()
    if (locale !== DEFAULT_LOCALE && url) await loadCatalog(locale, url)
    if (i18n.language !== locale) await i18n.changeLanguage(locale)
  })
  return queue
}

export function whenLocaleReady(callback: () => void): void {
  if (localeIsReady()) return callback()

  ensureLocale().then(callback)
}

// On the server, each render gets its own instance in the request's locale,
// so two renders never share a locale. Code that imports this module's i18n
// (as composer-target.ts does) gets the instance of the render in progress,
// which ServerRender (inertia/server-render.tsx) sets as the render starts.
let serverInstance: I18n | null = null

export function setServerInstance(instance: I18n): void {
  serverInstance = instance
}

export function createServerInstance(locale: string, catalog?: Catalog): I18n {
  const instance = i18n.createInstance()
  instance.init({
    fallbackLng: false,
    lng: locale,
    initAsync: false,
    interpolation: {
      escapeValue: false,
    },
    resources: catalog ? { en, [locale]: catalog } : { en },
  })
  return instance
}

export default new Proxy(i18n, {
  get(browserInstance, property) {
    const instance = serverInstance || browserInstance
    const value = Reflect.get(instance, property, instance)
    return typeof value === 'function' ? value.bind(instance) : value
  },
})
