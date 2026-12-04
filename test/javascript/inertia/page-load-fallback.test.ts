import {
  handleNonInertiaResponse,
  rememberVisit,
} from '@/inertia/page-load-fallback'

describe('a response that is not an Inertia response', () => {
  let assign: jest.Mock

  beforeEach(() => {
    assign = jest.fn()
    delete (window as any).location
    ;(window as any).location = new URL('https://exercism.org/about')
    ;(window as any).location.assign = assign
  })

  const visitStarted = (url: string) =>
    rememberVisit(
      new CustomEvent('inertia:start', {
        detail: { visit: { url: new URL(url) } },
      })
    )

  const httpException = (headers: Record<string, string>) =>
    new CustomEvent('inertia:httpException', {
      detail: { response: { status: 404, headers, data: '<html>' } },
      cancelable: true,
    })

  test('is loaded as a page, from the URL of the visit', () => {
    visitStarted('https://exercism.org/forum/threads/42?page=2')
    const event = httpException({ 'content-type': 'text/html' })
    handleNonInertiaResponse(event)

    expect(assign).toHaveBeenCalledWith(
      'https://exercism.org/forum/threads/42?page=2'
    )
  })

  test("has Inertia's overlay cancelled", () => {
    visitStarted('https://exercism.org/forum/threads/42')
    const event = httpException({})
    handleNonInertiaResponse(event)

    expect(event.defaultPrevented).toBe(true)
  })

  test('uses the latest visit, when one replaced another', () => {
    visitStarted('https://exercism.org/forum/old')
    visitStarted('https://exercism.org/forum/new')
    handleNonInertiaResponse(httpException({}))

    expect(assign).toHaveBeenCalledWith('https://exercism.org/forum/new')
  })

  test('an Inertia response is left to Inertia, even an error', () => {
    visitStarted('https://exercism.org/forum/threads/42')
    const event = httpException({ 'x-inertia': 'true' })
    handleNonInertiaResponse(event)

    expect(event.defaultPrevented).toBe(false)
    expect(assign).not.toHaveBeenCalled()
  })
})
