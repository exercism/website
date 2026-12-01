import { updateCsrfMetaTag, withCsrfToken } from '@/inertia/csrf'
import type { Page } from '@inertiajs/core'

beforeEach(() => {
  document.head.innerHTML = '<meta name="csrf-token" content="token-1">'
})

test('adds the token to requests that change something', () => {
  const config = withCsrfToken({ method: 'post', url: '/forum/posts' })

  expect(config.headers).toEqual({ 'X-CSRF-Token': 'token-1' })
})

test('leaves GET requests alone', () => {
  const config = withCsrfToken({ method: 'get', url: '/forum' })

  expect(config.headers).toBeUndefined()
})

test('never sends the token to another site', () => {
  const config = withCsrfToken({
    method: 'post',
    url: 'https://example.com/steal',
  })

  expect(config.headers).toBeUndefined()
})

test('keeps headers set by the caller', () => {
  const config = withCsrfToken({
    method: 'patch',
    url: '/forum/posts/1',
    headers: { 'X-Custom': 'yes' },
  })

  expect(config.headers).toEqual({
    'X-CSRF-Token': 'token-1',
    'X-Custom': 'yes',
  })
})

test('takes the latest token from each page', () => {
  updateCsrfMetaTag({ props: { csrfToken: 'token-2' } } as unknown as Page)

  const config = withCsrfToken({ method: 'delete', url: '/forum/posts/1' })
  expect(config.headers).toEqual({ 'X-CSRF-Token': 'token-2' })
})
