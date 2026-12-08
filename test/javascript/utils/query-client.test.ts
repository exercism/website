import { QueryClient } from '@tanstack/react-query'
import { getQueryClient } from '@/utils/query-client'

afterEach(() => {
  Reflect.deleteProperty(window, 'queryClient')
})

test('creates the shared client when no pack has made one yet', () => {
  const client = getQueryClient()

  expect(client).toBeInstanceOf(QueryClient)
  expect(window.queryClient).toBe(client)
})

test('returns the same client on every call', () => {
  expect(getQueryClient()).toBe(getQueryClient())
})

test('reuses a client made by another pack', () => {
  const existing = new QueryClient()
  window.queryClient = existing

  expect(getQueryClient()).toBe(existing)
})
