import type { ErrorEvent, EventHint } from '@sentry/react'

// Title a thrown Response as "403 for /api/v2/forum/tracks" and group it by
// endpoint, because Sentry would title every one "[object Response]" and put
// them all in one issue.
export function describeResponse(
  event: ErrorEvent,
  hint: EventHint | undefined
): ErrorEvent {
  const response = hint?.originalException
  if (!(response instanceof Response)) return event

  try {
    const path = new URL(response.url, window.location.origin).pathname
    const [first, ...rest] = event.exception?.values ?? [{}]
    return {
      ...event,
      exception: {
        ...event.exception,
        values: [
          { ...first, type: 'Error', value: `${response.status} for ${path}` },
          ...rest,
        ],
      },
      fingerprint: ['response', String(response.status), groupedPath(path)],
    }
  } catch {
    return event
  }
}

// Turn /posts/12 into /posts/:id, and /tracks/ruby/x into /tracks/:slug/x.
export function groupedPath(path: string): string {
  return path
    .replace(
      /\/[0-9a-f]{8}-?[0-9a-f]{4}-?[0-9a-f]{4}-?[0-9a-f]{4}-?[0-9a-f]{12}(?=\/|$)/gi,
      '/:uuid'
    )
    .replace(/\/\d+(?=\/|$)/g, '/:id')
    .replace(/\/reply-\d+(?=\/|$)/g, '/reply-:id')
    .replace(/\/payment_intents\/[^/:]+/g, '/payment_intents/:id')
    .replace(/\/(tracks|exercises|concepts|introducers)\/[^/:]+/g, '/$1/:slug')
    .replace(
      /\/(users|profiles|students|community_solutions)\/[^/:]+(?=\/)/g,
      '/$1/:handle'
    )
}
