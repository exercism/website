import React from 'react'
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

const HUNGARIAN = { 'test/ns': { hello: 'Szia', farewell: 'Viszlát' } }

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

function page(url: string, locale?: string, catalog?: Record<string, unknown>) {
  return {
    component: 'Test/Greeting',
    url,
    ...(locale ? { i18n: { locale, catalog } } : {}),
  }
}

function render(serverPage: { url: string }): string {
  return renderToString(withServerRender(<Greeting />, serverPage))
}

test('a page that uses useAppTranslation renders on the server in each request locale', () => {
  // An English page built before a Hungarian page renders still renders for
  // its own request
  const view = withServerRender(<Greeting />, page('/forum', 'en'))

  expect(render(page('/hu/forum?page=2', 'hu', HUNGARIAN))).toBe(
    '<a href="/hu/forum" title="5,9\u00a0E">Szia<!-- --> <!-- -->Viszlát</a>'
  )
  expect(renderToString(view)).toBe(
    '<a href="/forum" title="5.9K">Hello<!-- --> <!-- -->Goodbye</a>'
  )
  expect(render(page('/hu/forum', 'hu', HUNGARIAN))).toBe(
    '<a href="/hu/forum" title="5,9\u00a0E">Szia<!-- --> <!-- -->Viszlát</a>'
  )
})

test('a page with no locale renders in English', () => {
  expect(render(page('/forum'))).toBe(
    '<a href="/forum" title="5.9K">Hello<!-- --> <!-- -->Goodbye</a>'
  )
})

test('a key missing from the catalog renders as its key, as it does in the browser', () => {
  expect(
    render(page('/hu/forum', 'hu', { 'test/ns': { hello: 'Szia' } }))
  ).toBe(
    '<a href="/hu/forum" title="5,9\u00a0E">Szia<!-- --> <!-- -->farewell</a>'
  )
})

test('the locale and catalog come off the page, so they stay out of the HTML', () => {
  const serverPage = page('/hu/forum', 'hu', HUNGARIAN)

  render(serverPage)

  expect(serverPage).toEqual({ component: 'Test/Greeting', url: '/hu/forum' })
})
