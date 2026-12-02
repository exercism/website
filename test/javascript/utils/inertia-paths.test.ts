import {
  handleBeforeVisit,
  handleLinkClick,
  isInertiaUrl,
} from '@/utils/inertia-paths'

const inertiaPaths = {
  locales: ['de', 'es-419'],
  paths: [
    { pattern: '^/about(?:\\.(?:[^/.?]+))?/?$', localized: true },
    { pattern: '^/forum/threads/(?:[^/.?]+)/?$', localized: true },
    { pattern: '^/challenges/(?:[^/.?]+)/?$', localized: false },
  ],
}

const current = new URL('https://exercism.org/tracks')

const isInertia = (url: string, from: URL = current) =>
  isInertiaUrl(url, from, inertiaPaths)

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
    expect(isInertia('/fr/about')).toBe(false)
  })

  test('matches with a query string, a hash and a trailing slash', () => {
    expect(isInertia('/about?ref=header')).toBe(true)
    expect(isInertia('/about/')).toBe(true)
    expect(isInertia('/about#team')).toBe(true)
  })

  test('matches paths with parameters', () => {
    expect(isInertia('/forum/threads/42')).toBe(true)
    expect(isInertia('/de/forum/threads/42')).toBe(true)
    expect(isInertia('/forum/threads/42/edit')).toBe(false)
  })

  test('accepts a locale prefix only on localized paths', () => {
    expect(isInertia('/challenges/hello')).toBe(true)
    expect(isInertia('/de/challenges/hello')).toBe(false)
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

  test('leaves everything to Turbo without a list', () => {
    expect(isInertiaUrl('/about', current, null)).toBe(false)
  })
})

describe('the event handlers', () => {
  let assign: jest.Mock

  beforeEach(() => {
    assign = jest.fn()
    delete (window as any).location
    ;(window as any).location = new URL('https://exercism.org/tracks')
    ;(window as any).location.assign = assign
    document.head.innerHTML = `<meta name="inertia-paths" content='${JSON.stringify(
      inertiaPaths
    )}'>`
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
