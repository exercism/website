import * as Sentry from '@sentry/react'
import { reportError } from '@/utils/forum/report-error'

jest.mock('@sentry/react', () => ({ captureException: jest.fn() }))

describe('reportError', () => {
  beforeEach(() => jest.clearAllMocks())

  it('reports a failed response', () => {
    const response = new Response('', { status: 500 })
    reportError(response)
    expect(Sentry.captureException).toHaveBeenCalledWith(response)
  })

  it('reports a forbidden response from the app', () => {
    reportError(new Response('{}', { status: 403 }))
    expect(Sentry.captureException).toHaveBeenCalled()
  })

  it('ignores a rate limit', () => {
    reportError(new Response('', { status: 429 }))
    expect(Sentry.captureException).not.toHaveBeenCalled()
  })

  it("ignores Cloudflare's challenge", () => {
    reportError(
      new Response('', {
        status: 403,
        headers: { 'cf-mitigated': 'challenge' },
      })
    )
    expect(Sentry.captureException).not.toHaveBeenCalled()
  })

  it('reports an error that is not a response', () => {
    const error = new Error('Network down')
    reportError(error)
    expect(Sentry.captureException).toHaveBeenCalledWith(error)
  })
})
