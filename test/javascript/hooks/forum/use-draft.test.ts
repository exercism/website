import { renderHook } from '@testing-library/react'
import { useDraft } from '@/hooks/forum/use-draft'
import { saveDraft, saveDraftOnLeave } from '@/utils/forum/api'

jest.mock('@/utils/forum/api', () => ({
  saveDraft: jest.fn(() => Promise.resolve()),
  saveDraftOnLeave: jest.fn(() => Promise.resolve()),
  deleteDraft: jest.fn(() => Promise.resolve()),
}))
jest.mock('@/utils/forum/report-error', () => ({ reportError: jest.fn() }))

beforeEach(() => jest.clearAllMocks())

const draft = { contentMarkdown: 'Hello' }

it('sends a waiting change with a normal request when the composer closes', () => {
  const { result, unmount } = renderHook(() => useDraft('reply-7'))
  result.current.update(draft)

  unmount()

  expect(saveDraft).toHaveBeenCalledWith('reply-7', draft)
  expect(saveDraftOnLeave).not.toHaveBeenCalled()
})

it('sends a waiting change with a keepalive request when the page closes', () => {
  const { result } = renderHook(() => useDraft('reply-7'))
  result.current.update(draft)

  window.dispatchEvent(new Event('pagehide'))

  expect(saveDraftOnLeave).toHaveBeenCalledWith('reply-7', draft)
  expect(saveDraft).not.toHaveBeenCalled()
})
