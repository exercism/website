import type { ErrorEvent } from '@sentry/react'
import { describeResponse, groupedPath } from '@/utils/sentry-response'

const event = (): ErrorEvent => ({
  type: undefined,
  exception: {
    values: [
      {
        type: 'Error',
        value: '[object Response]',
        mechanism: { type: 'generic', handled: true },
      },
    ],
  },
})

function response(status: number, url: string): Response {
  const res = new Response('', { status })
  Object.defineProperty(res, 'url', { value: url })
  return res
}

describe('describeResponse', () => {
  it('titles a Response with its status and path, and groups it by endpoint', () => {
    const original = response(
      403,
      'https://exercism.org/api/v2/forum/posts/123/revisions?locale=fr'
    )

    const described = describeResponse(event(), { originalException: original })

    expect(described.exception?.values?.[0]).toEqual({
      type: 'Error',
      value: '403 for /api/v2/forum/posts/123/revisions',
      mechanism: { type: 'generic', handled: true },
    })
    expect(described.fingerprint).toEqual([
      'response',
      '403',
      '/api/v2/forum/posts/:id/revisions',
    ])
  })

  it('leaves an Error untouched', () => {
    const original = event()
    expect(
      describeResponse(original, { originalException: new Error('Oops') })
    ).toBe(original)
  })

  it('leaves a value that is not an Error untouched', () => {
    const original = event()
    expect(describeResponse(original, { originalException: 'Oops' })).toBe(
      original
    )
    expect(describeResponse(original, undefined)).toBe(original)
  })

  it('leaves the event untouched if the Response cannot be read', () => {
    const original = event()
    const broken = new Response('', { status: 500 })
    Object.defineProperty(broken, 'url', {
      get() {
        throw new TypeError('Illegal invocation')
      },
    })

    expect(describeResponse(original, { originalException: broken })).toBe(
      original
    )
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
    ['/api/v2/forum/users/autocomplete', '/api/v2/forum/users/autocomplete'],
    [
      '/api/v2/moderation/users/jane/approve',
      '/api/v2/moderation/users/:handle/approve',
    ],
    [
      '/api/v2/solutions/0b1c2d3e4f5a67890b1c2d3e4f5a6789/submissions',
      '/api/v2/solutions/:uuid/submissions',
    ],
    [
      '/api/v2/tracks/ruby/exercises/bob/start',
      '/api/v2/tracks/:slug/exercises/:slug/start',
    ],
    [
      '/api/v2/payments/payment_intents/pi_3Us1RGEoOT0Jqx0U1fd3UAL7/failed',
      '/api/v2/payments/payment_intents/:id/failed',
    ],
  ])('turns %s into %s', (path, grouped) => {
    expect(groupedPath(path)).toBe(grouped)
  })
})
