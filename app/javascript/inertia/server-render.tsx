import React from 'react'
import { I18nextProvider } from 'react-i18next'
import type { i18n as I18n } from 'i18next'
import {
  createServerInstance,
  setServerInstance,
  type Catalog,
} from '@/i18n/i18n'
import { setServerPathname } from '@/inertia/current-path'
import { setServerLocale } from '@/utils/page-locale'

// Rails adds the request's locale and its frontend catalog to the page it
// sends the SSR server (see InertiaSsrLocale in
// config/initializers/inertia_rails.rb), so the server renders the same text
// as the browser's first render. They come off the page here, because the
// server writes the page into the HTML after this, and the catalog is large.
type ServerPage = {
  url: string
  i18n?: { locale: string; catalog?: Catalog }
}

export function withServerRender(
  app: React.ReactElement,
  page: { url: string }
): React.ReactElement {
  const serverPage = page as ServerPage
  const { locale = 'en', catalog } = serverPage.i18n || {}
  delete serverPage.i18n

  return (
    <ServerRender
      locale={locale}
      i18n={createServerInstance(locale, catalog)}
      pathname={new URL(serverPage.url, 'http://localhost').pathname}
    >
      {app}
    </ServerRender>
  )
}

// A render is synchronous, so what this sets as it starts holds until the
// render ends.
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
  setServerLocale(locale)
  setServerInstance(i18n)
  setServerPathname(pathname)

  return <I18nextProvider i18n={i18n}>{children}</I18nextProvider>
}
