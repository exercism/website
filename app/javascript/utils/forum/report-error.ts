import * as Sentry from '@sentry/react'

// For calls made in the background. sendRequest rejects with the Response, and
// a rate limit is normal while someone types, so it isn't reported.
export function reportError(error: unknown): void {
  if (error instanceof Response) {
    reportResponse(error)
  } else {
    Sentry.captureException(error)
  }
}

// Give each endpoint its own issue, such as "403 for /api/v2/forum/tracks",
// with the ids in its path grouped, so one endpoint isn't hundreds of issues.
function reportResponse(response: Response): void {
  if (response.status === 429) {
    return
  }
  const path = new URL(response.url, window.location.origin).pathname
  Sentry.captureException(new Error(`${response.status} for ${path}`), {
    fingerprint: ['forum-response', String(response.status), groupedPath(path)],
  })
}

// Turn /posts/12 into /posts/:id, and /tracks/ruby/x into /tracks/:slug/x.
export function groupedPath(path: string): string {
  return path
    .replace(/\/\d+(?=\/|$)/g, '/:id')
    .replace(/\/reply-\d+(?=\/|$)/g, '/reply-:id')
    .replace(/\/tracks\/[^/]+(?=\/)/g, '/tracks/:slug')
    .replace(/\/users\/[^/]+(?=\/)/g, '/users/:handle')
}
