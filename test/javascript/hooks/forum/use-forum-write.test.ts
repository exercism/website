import { act, renderHook } from '@testing-library/react'
import toast from 'react-hot-toast'
import { useForumWrite } from '@/hooks/forum/use-forum-write'
import { ForumRequestError } from '@/utils/forum/errors'
import { reportError } from '@/utils/forum/report-error'

jest.mock('react-hot-toast', () => ({
  __esModule: true,
  default: { error: jest.fn() },
}))
jest.mock('@/utils/forum/report-error', () => ({ reportError: jest.fn() }))

describe('useForumWrite', () => {
  beforeEach(() => jest.clearAllMocks())

  it("shows the server's reason for a refusal, without reporting it", async () => {
    const { result } = renderHook(() => useForumWrite())

    await act(() =>
      result.current.run(async () => {
        throw new ForumRequestError('Slow down')
      }, 'Fallback')
    )

    expect(toast.error).toHaveBeenCalledWith('Slow down')
    expect(reportError).not.toHaveBeenCalled()
  })

  it('reports a failure with no reason, and shows the fallback', async () => {
    const failure = new Error('network')
    const { result } = renderHook(() => useForumWrite())

    await act(() =>
      result.current.run(async () => {
        throw failure
      }, 'Fallback')
    )

    expect(toast.error).toHaveBeenCalledWith('Fallback')
    expect(reportError).toHaveBeenCalledWith(failure)
  })

  it('shows the problem where the caller asks', async () => {
    const showProblem = jest.fn()
    const { result } = renderHook(() => useForumWrite())

    await act(() =>
      result.current.run(
        async () => {
          throw new ForumRequestError('Slow down')
        },
        'Fallback',
        showProblem
      )
    )

    expect(showProblem).toHaveBeenCalledWith('Slow down')
    expect(toast.error).not.toHaveBeenCalled()
  })

  it('ignores a second write while one is running', async () => {
    let finish = () => {}
    const first = jest.fn(
      () => new Promise<void>((resolve) => (finish = resolve))
    )
    const second = jest.fn(async () => {})
    const { result } = renderHook(() => useForumWrite())

    let running: Promise<void> = Promise.resolve()
    act(() => {
      running = result.current.run(first, 'Fallback')
    })
    expect(result.current.busy).toBe(true)
    await act(() => result.current.run(second, 'Fallback'))
    await act(async () => {
      finish()
      await running
    })

    expect(second).not.toHaveBeenCalled()
    expect(result.current.busy).toBe(false)
  })
})
