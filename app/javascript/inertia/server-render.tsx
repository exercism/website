import React from 'react'
import { readFileSync } from 'node:fs'
import { join } from 'node:path'
import { I18nextProvider } from 'react-i18next'
import type { i18n as I18n } from 'i18next'
import {
  createServerInstance,
  englishInstance,
  type Catalog,
} from '@/i18n/i18n'
import { DEFAULT_LOCALE } from '@/utils/page-locale'
import { setServerRenderState } from '@/inertia/server-render-state'

// Every page's i18n prop names its locale and the version of the locale's
// frontend catalog, which the browser loads before it hydrates (see
// Inertia::Page#i18n). Rails writes each version to its own file under the
// Rails root, where Puma starts the SSR server, so the server reads the same
// version. If the file is missing, the render fails and the page renders in
// the browser.
type I18nProp = { locale: string; catalogHash: string | null }

const instances = new Map<string, { hash: string | null; i18n: I18n }>()

function instanceFor({ locale, catalogHash }: I18nProp): I18n {
  if (locale === DEFAULT_LOCALE) return englishInstance

  const cached = instances.get(locale)
  if (cached && cached.hash === catalogHash) return cached.i18n

  const i18n = createServerInstance(
    locale,
    catalogHash ? readCatalog(locale, catalogHash) : undefined
  )
  instances.set(locale, { hash: catalogHash, i18n })
  return i18n
}

function readCatalog(locale: string, hash: string): Catalog {
  const path = join(process.cwd(), 'tmp/i18n/frontend', locale, `${hash}.json`)

  return JSON.parse(readFileSync(path, 'utf8'))
}

export function withServerRender(
  app: React.ReactElement,
  page: { url: string; props: Record<string, unknown> }
): React.ReactElement {
  const i18nProp = page.props.i18n as I18nProp | undefined

  return (
    <ServerRender
      locale={i18nProp?.locale ?? DEFAULT_LOCALE}
      i18n={i18nProp ? instanceFor(i18nProp) : englishInstance}
      pathname={new URL(page.url, 'http://localhost').pathname}
    >
      {app}
    </ServerRender>
  )
}

// Sets what the server is rendering as the render starts
function ServerRender({
  locale,
  i18n,
  pathname,
  children,
}: {
  locale: string
  i18n: I18n
  pathname: string
  children: React.ReactNode
}): JSX.Element {
  setServerRenderState({ locale, pathname, i18n })

  return <I18nextProvider i18n={i18n}>{children}</I18nextProvider>
}
