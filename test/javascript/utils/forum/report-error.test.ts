import * as Sentry from '@sentry/react'
import { groupedPath, reportError } from '@/utils/forum/report-error'

jest.mock('@sentry/react', () => ({ captureException: jest.fn() }))

function response(status: number, url: string): Response {
  const res = new Response('', { status })
  Object.defineProperty(res, 'url', { value: url })
  return res
}

describe('reportError', () => {
  beforeEach(() => jest.clearAllMocks())

  it('reports a failed response with its status and path', () => {
    reportError(
      response(403, 'https://exercism.org/api/v2/forum/tracks?locale=fr')
    )
    expect(Sentry.captureException).toHaveBeenCalledWith(
      new Error('403 for /api/v2/forum/tracks'),
      { fingerprint: ['forum-response', '403', '/api/v2/forum/tracks'] }
    )
  })

  it('groups the ids in the path', () => {
    reportError(
      response(500, 'https://exercism.org/api/v2/forum/posts/123/revisions')
    )
    expect(Sentry.captureException).toHaveBeenCalledWith(
      new Error('500 for /api/v2/forum/posts/123/revisions'),
      {
        fingerprint: [
          'forum-response',
          '500',
          '/api/v2/forum/posts/:id/revisions',
        ],
      }
    )
  })

  it('ignores a rate limit', () => {
    reportError(response(429, 'https://exercism.org/api/v2/forum/search/quick'))
    expect(Sentry.captureException).not.toHaveBeenCalled()
  })

  it('reports an error that is not a response as it is', () => {
    const error = new Error('Network down')
    reportError(error)
    expect(Sentry.captureException).toHaveBeenCalledWith(error)
  })
})

describe('groupedPath', () => {
  it.each([
    ['/api/v2/forum/tracks', '/api/v2/forum/tracks'],
    [
      '/api/v2/forum/tracks/ruby/exercises',
      '/api/v2/forum/tracks/:slug/exercises',
    ],
    ['/api/v2/forum/threads/42/views', '/api/v2/forum/threads/:id/views'],
    ['/api/v2/forum/drafts/reply-42', '/api/v2/forum/drafts/reply-:id'],
    ['/api/v2/forum/drafts/new-thread', '/api/v2/forum/drafts/new-thread'],
    [
      '/api/v2/moderation/users/jane/approve',
      '/api/v2/moderation/users/:handle/approve',
    ],
    ['/api/v2/forum/users/autocomplete', '/api/v2/forum/users/autocomplete'],
    ['/api/v2/conversations/7', '/api/v2/conversations/:id'],
  ])('turns %s into %s', (path, grouped) => {
    expect(groupedPath(path)).toBe(grouped)
  })
})
