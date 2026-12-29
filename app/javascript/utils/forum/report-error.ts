import * as Sentry from '@sentry/react'

// For calls made in the background. sendRequest rejects with the Response, and
// a rate limit is normal while someone types, so it isn't reported. Neither is
// Cloudflare's challenge to a signed-out visitor, which the app never sees.
export function reportError(error: unknown): void {
  if (error instanceof Response && expected(error)) {
    return
  }
  Sentry.captureException(error)
}

const expected = (response: Response): boolean =>
  response.status === 429 ||
  response.headers.get('cf-mitigated') === 'challenge'
