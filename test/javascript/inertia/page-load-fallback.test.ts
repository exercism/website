import {
  PAGE_GONE_EVENT,
  forgetVisit,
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

describe('a live refresh that fails', () => {
  let assign: jest.Mock
  const gone = jest.fn()

  beforeEach(() => {
    assign = jest.fn()
    gone.mockClear()
    delete (window as any).location
    ;(window as any).location = new URL('https://exercism.org/forum/t/a/1')
    ;(window as any).location.assign = assign
    document.addEventListener(PAGE_GONE_EVENT, gone)
  })

  afterEach(() => {
    document.removeEventListener(PAGE_GONE_EVENT, gone)
    finished(link)
  })

  const started = (visit: Record<string, unknown>) =>
    rememberVisit(new CustomEvent('inertia:start', { detail: { visit } }))
  const finished = (visit: Record<string, unknown>) =>
    forgetVisit(new CustomEvent('inertia:finish', { detail: { visit } }))

  const refresh = (): any => ({
    id: 'refresh',
    url: new URL('https://exercism.org/forum/t/a/1'),
    async: true,
    preserveErrors: true,
  })
  const link = { id: 'link', url: new URL('https://exercism.org/forum/new') }

  test('leaves the page as it is', () => {
    const visit = refresh()
    started(visit)

    expect(visit.onHttpException({ status: 429 })).toBe(false)
    expect(visit.onNetworkError(new Error())).toBe(false)
    expect(assign).not.toHaveBeenCalled()
    expect(gone).not.toHaveBeenCalled()
  })

  test('does not change what a failed visit loads', () => {
    started(link)
    started(refresh())
    handleNonInertiaResponse(
      new CustomEvent('inertia:httpException', {
        detail: { response: { status: 404, headers: {} } },
        cancelable: true,
      })
    )

    expect(assign).toHaveBeenCalledWith('https://exercism.org/forum/new')
  })

  test('says the page has gone if it is a 404', () => {
    const visit = refresh()
    started(visit)

    expect(visit.onHttpException({ status: 404 })).toBe(false)
    expect(gone).toHaveBeenCalledTimes(1)
  })

  test('says nothing if the reader is already leaving the page', () => {
    const visit = refresh()
    started(visit)
    started(link)
    visit.onHttpException({ status: 404 })
    expect(gone).not.toHaveBeenCalled()

    finished(link)
    visit.onHttpException({ status: 404 })
    expect(gone).toHaveBeenCalledTimes(1)
  })
})
