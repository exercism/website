import React from 'react'
import { mkdirSync, rmSync, writeFileSync } from 'node:fs'
import { join } from 'node:path'
import { renderToString } from 'react-dom/server'
import { withServerRender } from '@/inertia/server-render'
import { forumPath } from '@/utils/forum/urls'
import { formatCount } from '@/utils/forum/format'
import { useAppTranslation } from '@/i18n/useAppTranslation'
import i18n from '@/i18n/i18n'

jest.mock('@sentry/react', () => ({
  captureMessage: jest.fn(),
  captureException: jest.fn(),
}))
jest.mock('@/i18n/en', () => ({
  __esModule: true,
  default: { 'test/ns': { hello: 'Hello', farewell: 'Goodbye' } },
}))

// Rails writes each catalog version here (TranslationRepo.ssr_frontend_catalog_path)
const CATALOGS = join(process.cwd(), 'tmp/i18n/frontend/hu')
const RUN = `${process.pid}${Date.now()}`

function publish(hash: string, catalog: Record<string, unknown>): string {
  mkdirSync(CATALOGS, { recursive: true })
  writeFileSync(join(CATALOGS, `${RUN}${hash}.json`), JSON.stringify(catalog))
  return `${RUN}${hash}`
}

afterAll(() => {
  ;['a', 'b', 'c'].forEach((hash) =>
    rmSync(join(CATALOGS, `${RUN}${hash}.json`), { force: true })
  )
})

// Translates with the hook and with the module's i18n (as composer-target.ts
// does), formats a number in the page's locale, and builds a link that keeps
// the page's locale prefix
function Greeting(): JSX.Element {
  const { t } = useAppTranslation('test/ns')

  return (
    <a href={forumPath()} title={formatCount(5900)}>
      {t('hello')} {i18n.t('test/ns:farewell')}
    </a>
  )
}

function page(url: string, locale: string, catalogHash: string | null = null) {
  return { url, props: { i18n: { locale, catalogHash } } }
}

function render(serverPage: ReturnType<typeof page>): string {
  return renderToString(withServerRender(<Greeting />, serverPage))
}

const ENGLISH =
  '<a href="/forum" title="5.9K">Hello<!-- --> <!-- -->Goodbye</a>'
const HUNGARIAN =
  '<a href="/hu/forum" title="5,9\u00a0E">Szia<!-- --> <!-- -->Viszlát</a>'

test('a page that uses useAppTranslation renders on the server in each request locale', () => {
  const hash = publish('a', {
    'test/ns': { hello: 'Szia', farewell: 'Viszlát' },
  })

  // An English page built before a Hungarian page renders still renders in
  // English
  const view = withServerRender(<Greeting />, page('/forum', 'en'))

  expect(render(page('/hu/forum?page=2', 'hu', hash))).toBe(HUNGARIAN)
  expect(renderToString(view)).toBe(ENGLISH)
  expect(render(page('/hu/forum', 'hu', hash))).toBe(HUNGARIAN)
})

test('a page renders with the catalog version its props name', () => {
  const first = publish('b', {
    'test/ns': { hello: 'Szia', farewell: 'Viszlát' },
  })
  const second = publish('c', { 'test/ns': { hello: 'Helló' } })

  expect(render(page('/hu/forum', 'hu', first))).toBe(HUNGARIAN)
  expect(render(page('/hu/forum', 'hu', second))).toBe(
    '<a href="/hu/forum" title="5,9\u00a0E">Helló<!-- --> <!-- -->farewell</a>'
  )
})

test('a page fails to render on the server if its catalog version is missing', () => {
  expect(() => render(page('/hu/forum', 'hu', `${RUN}missing`))).toThrow(
    /ENOENT/
  )
})
