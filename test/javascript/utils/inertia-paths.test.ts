import {
  INERTIA_PATHS,
  handleBeforeVisit,
  handleLinkClick,
  isInertiaUrl,
} from '@/utils/inertia-paths'

const paths = [
  ...INERTIA_PATHS,
  /^\/payments\/invoices\/[^/]+$/,
  /^\/challenges\/[^/]+$/,
]

const current = new URL('https://exercism.org/tracks')

const isInertia = (url: string, from: URL = current) =>
  isInertiaUrl(url, from, paths)

test('the list has the four moderation pages', () => {
  expect(isInertiaUrl('/moderation/review/users', current)).toBe(true)
  expect(isInertiaUrl('/moderation/review/posts', current)).toBe(true)
  expect(isInertiaUrl('/moderation/users', current)).toBe(true)
  expect(isInertiaUrl('/moderation/blocked_domains', current)).toBe(true)
  expect(isInertiaUrl('/moderation', current)).toBe(false)
})

test('the list starts with the about page', () => {
  expect(isInertiaUrl('/about', current)).toBe(true)
  expect(isInertiaUrl('/about/team', current)).toBe(false)
})

test('the list has the messages pages', () => {
  expect(isInertiaUrl('/messages', current)).toBe(true)
  expect(isInertiaUrl('/messages/12', current)).toBe(true)
  expect(isInertiaUrl('/de/messages/12', current)).toBe(true)
  expect(isInertiaUrl('/messages/12/other', current)).toBe(false)
})

test('the list has the exercise editor', () => {
  expect(isInertiaUrl('/tracks/ruby/exercises/bob/edit', current)).toBe(true)
  expect(isInertiaUrl('/de/tracks/ruby/exercises/bob/edit', current)).toBe(true)
  expect(isInertiaUrl('/tracks/ruby/exercises/bob', current)).toBe(false)
})

test('the list has the experimental editor', () => {
  expect(isInertiaUrl('/admin/experimental_editors/jq/bob', current)).toBe(true)
  expect(isInertiaUrl('/admin/experimental_editors', current)).toBe(false)
})

test('the list has every forum page', () => {
  expect(isInertiaUrl('/forum', current)).toBe(true)
  expect(isInertiaUrl('/forum/t/hello/12', current)).toBe(true)
  expect(isInertiaUrl('/forum/search?q=a', current)).toBe(true)
  expect(isInertiaUrl('/forums', current)).toBe(false)
  expect(isInertiaUrl('/de/forum', current)).toBe(true)
  expect(isInertiaUrl('/pt-BR/forum/t/hello/12', current)).toBe(true)
})

describe('isInertiaUrl', () => {
  test('matches an Inertia path', () => {
    expect(isInertia('/about')).toBe(true)
    expect(isInertia('https://exercism.org/about')).toBe(true)
  })

  test('leaves other paths to Turbo', () => {
    expect(isInertia('/about/team')).toBe(false)
    expect(isInertia('/tracks/ruby')).toBe(false)
    expect(isInertia('/')).toBe(false)
  })

  test('matches with a locale prefix', () => {
    expect(isInertia('/de/about')).toBe(true)
    expect(isInertia('/es-419/about')).toBe(true)
    expect(isInertia('/xx/about')).toBe(false)
    expect(isInertia('/en/about')).toBe(false)
  })

  test('matches with a query string, a hash and a trailing slash', () => {
    expect(isInertia('/about?ref=header')).toBe(true)
    expect(isInertia('/about/')).toBe(true)
    expect(isInertia('/de/about/?ref=x#team')).toBe(true)
    expect(isInertia('/about#team')).toBe(true)
  })

  test('matches paths with parameters', () => {
    expect(isInertia('/payments/invoices/42')).toBe(true)
    expect(isInertia('/de/payments/invoices/42/')).toBe(true)
    expect(isInertia('/payments/invoices/42/edit')).toBe(false)
  })

  test('ignores a visit to a hash on the current page', () => {
    const onAbout = new URL('https://exercism.org/about')

    expect(isInertia('/about#team', onAbout)).toBe(false)
    expect(isInertia('#team', onAbout)).toBe(false)
    expect(isInertia('/about?page=2', onAbout)).toBe(true)
  })

  test('ignores other sites', () => {
    expect(isInertia('https://example.com/about')).toBe(false)
  })
})

describe('the event handlers', () => {
  let assign: jest.Mock

  beforeEach(() => {
    assign = jest.fn()
    delete (window as any).location
    ;(window as any).location = new URL('https://exercism.org/tracks')
    ;(window as any).location.assign = assign
  })

  const turboEvent = (type: string, url: string) =>
    new CustomEvent(type, { detail: { url }, cancelable: true })

  test('a Turbo visit to an Inertia page is cancelled and loaded in full', () => {
    const event = turboEvent('turbo:before-visit', '/de/about?x=1')
    handleBeforeVisit(event)

    expect(event.defaultPrevented).toBe(true)
    expect(assign).toHaveBeenCalledWith('/de/about?x=1')
  })

  test('a Turbo visit to any other page is left to Turbo', () => {
    const event = turboEvent('turbo:before-visit', '/tracks/ruby')
    handleBeforeVisit(event)

    expect(event.defaultPrevented).toBe(false)
    expect(assign).not.toHaveBeenCalled()
  })

  test('a Turbo visit from an Inertia page is cancelled and loaded in full', () => {
    // As layouts/inertia.html.haml renders it
    const page = document.createElement('script')
    page.dataset.page = 'app'
    page.type = 'application/json'
    document.body.appendChild(page)

    const event = turboEvent('turbo:before-visit', '/tracks/ruby')
    handleBeforeVisit(event)

    expect(event.defaultPrevented).toBe(true)
    expect(assign).toHaveBeenCalledWith('/tracks/ruby')
    page.remove()
  })

  test('a click on a link to an Inertia page is cancelled so the browser follows it', () => {
    const event = turboEvent('turbo:click', '/about')
    const later = jest.fn()
    document.addEventListener('turbo:click', later)
    document.addEventListener('turbo:click', handleLinkClick, true)
    document.dispatchEvent(event)

    expect(event.defaultPrevented).toBe(true)
    expect(later).not.toHaveBeenCalled()
    expect(assign).not.toHaveBeenCalled()
    document.removeEventListener('turbo:click', later)
    document.removeEventListener('turbo:click', handleLinkClick, true)
  })

  test('a click on any other link is left to Turbo', () => {
    const event = turboEvent('turbo:click', '/tracks/ruby')
    handleLinkClick(event)

    expect(event.defaultPrevented).toBe(false)
  })
})
