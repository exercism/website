import React from 'react'
import { act, render } from '@testing-library/react'
import { ReadingTracker } from '@/components/forum/thread/ReadingTracker'
import type { ForumPost } from '@/components/forum/types'
import { PAGE_GONE_EVENT } from '@/inertia/page-load-fallback'
import { updateReading } from '@/utils/forum/api'
import { reportError } from '@/utils/forum/report-error'

jest.mock('@/hooks/forum/use-viewer', () => ({
  useViewer: () => ({ handle: 'iHiD' }),
}))
jest.mock('@/utils/forum/api', () => ({ updateReading: jest.fn() }))
jest.mock('@/utils/forum/report-error', () => ({ reportError: jest.fn() }))

const mockUpdateReading = updateReading as jest.Mock
let seen: (entries: unknown[]) => void

class FakeResponse {
  constructor(public status: number) {}
}

describe('ReadingTracker', () => {
  beforeEach(() => {
    jest.useFakeTimers()
    mockUpdateReading.mockReset().mockResolvedValue(undefined)
    ;(reportError as jest.Mock).mockClear()
    global.Response = FakeResponse as unknown as typeof Response
    global.IntersectionObserver = class {
      constructor(callback: (entries: unknown[]) => void) {
        seen = callback
      }
      observe() {}
      disconnect() {}
    } as unknown as typeof IntersectionObserver
  })
  afterEach(() => jest.useRealTimers())

  const readPost = () => {
    const view = render(
      <ReadingTracker threadId={7} posts={[{ id: 1 } as ForumPost]} />
    )
    seen([{ isIntersecting: true, target: { dataset: { postNumber: '3' } } }])
    return view
  }

  it('saves what was read when the reader leaves', () => {
    readPost().unmount()

    expect(updateReading).toHaveBeenCalledWith(7, 3)
  })

  it('saves nothing once the thread has gone', () => {
    const view = readPost()

    document.dispatchEvent(new CustomEvent(PAGE_GONE_EVENT))
    jest.runAllTimers()
    view.unmount()

    expect(updateReading).not.toHaveBeenCalled()
  })

  it('reports a failed save, unless the thread had just gone', async () => {
    for (const [status, reports] of [
      [404, 0],
      [500, 1],
    ]) {
      mockUpdateReading.mockRejectedValueOnce(new FakeResponse(status))
      const view = readPost()
      await act(async () => {
        jest.runAllTimers()
      })
      expect(reportError).toHaveBeenCalledTimes(reports)
      view.unmount()
    }
  })
})
