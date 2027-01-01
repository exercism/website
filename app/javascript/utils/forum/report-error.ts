import * as Sentry from '@sentry/react'

// For calls made in the background. sendRequest rejects with the Response, and
// a rate limit is normal while someone types, so it isn't reported.
export function reportError(error: unknown): void {
  if (error instanceof Response && error.status === 429) {
    return
  }
  Sentry.captureException(error)
}
