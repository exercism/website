import { renderHook } from '@testing-library/react'
import { useRefreshOnReturn } from '@/hooks/forum/use-refresh-on-return'
const mockRefreshReload = jest.fn()
let mockListeners: ((event: { detail: { type: string } }) => void)[] = []
jest.mock('@inertiajs/react', () => ({
  router: {
    reload: (...args: unknown[]) => mockRefreshReload(...args),
    on: (_name: string, cb: (event: { detail: { type: string } }) => void) => {
      mockListeners.push(cb)
      return () => {
        mockListeners = mockListeners.filter((l) => l !== cb)
      }
    },
  },
}))

const only = ['thread_states', 'counts', 'tab_counts']
const visit = (type: string) =>
  mockListeners.slice().forEach((l) => l({ detail: { type } }))

describe('useRefreshOnReturn', () => {
  beforeEach(() => {
    mockRefreshReload.mockClear()
  })

  test('reloads only the given props when Back restored this page', () => {
    renderHook(() => useRefreshOnReturn(only)).unmount()
    visit('visit')
    visit('history')
    renderHook(() => useRefreshOnReturn(only))

    expect(mockRefreshReload).toHaveBeenCalledTimes(1)
    expect(mockRefreshReload).toHaveBeenCalledWith({ only })
  })

  test('does not reload when a link click opens the page after a Back', () => {
    renderHook(() => useRefreshOnReturn(only)).unmount()
    visit('history')
    visit('visit')
    renderHook(() => useRefreshOnReturn(only))

    expect(mockRefreshReload).not.toHaveBeenCalled()
  })
})
