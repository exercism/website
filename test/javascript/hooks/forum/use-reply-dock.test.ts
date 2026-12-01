import { router } from '@inertiajs/react'
import { openReplyDock, useReplyDock } from '@/hooks/forum/use-reply-dock'

jest.mock('@inertiajs/react', () => ({ router: { reload: jest.fn() } }))

const mockReload = router.reload as jest.MockedFunction<typeof router.reload>
const thread = { id: 71, slug: 'welcome', title: 'Welcome' }
const toAlice = { thread, replyTo: { id: 9, number: 6, handle: 'alice' } }
const toBob = { thread, replyTo: { id: 4, number: 4, handle: 'bob' } }
const draft = { content_markdown: 'Half written' }

// Answers the request for the draft.
function answer(props: Record<string, unknown>) {
  const options = mockReload.mock.calls[mockReload.mock.calls.length - 1][0]
  options?.onSuccess?.({ props } as never)
  options?.onFinish?.({} as never)
}

describe('openReplyDock', () => {
  beforeEach(() => {
    jest.clearAllMocks()
    useReplyDock.getState().close()
  })

  it('opens on the post being replied to, and moves to another post', () => {
    openReplyDock(toAlice)
    openReplyDock(toBob)

    expect(useReplyDock.getState().target).toEqual(toBob)
  })

  it('gives each quote a new id, and keeps the post being replied to', () => {
    openReplyDock(toAlice)
    openReplyDock(toBob, { markdown: '> one', handle: 'bob' })
    const first = useReplyDock.getState().quote
    openReplyDock(toBob, { markdown: '> one', handle: 'bob' })

    expect(useReplyDock.getState().target).toEqual(toAlice)
    expect(useReplyDock.getState().quote?.markdown).toBe('> one')
    expect(useReplyDock.getState().quote?.id).not.toBe(first?.id)
  })

  it('opens on the quoted post when it was closed', () => {
    openReplyDock(toBob, { markdown: '> one', handle: 'bob' })

    expect(useReplyDock.getState().target).toEqual(toBob)
  })

  it('loads the draft once for each thread', () => {
    openReplyDock(toAlice)
    expect(useReplyDock.getState().draft).toBeUndefined()

    answer({ reply_draft: draft })
    openReplyDock(toBob)

    expect(mockReload).toHaveBeenCalledTimes(1)
    expect(mockReload).toHaveBeenCalledWith(
      expect.objectContaining({ only: ['reply_draft'] })
    )
    expect(useReplyDock.getState().draft).toEqual(draft)
  })

  it('has no draft when there is none, or when it fails to load', () => {
    openReplyDock(toAlice)
    answer({ reply_draft: null })
    expect(useReplyDock.getState().draft).toBeNull()

    useReplyDock.getState().close()
    openReplyDock(toAlice)
    mockReload.mock.calls[1][0]?.onFinish?.({} as never)
    expect(useReplyDock.getState().draft).toBeNull()
  })

  it('ignores a draft that arrives after the dock has moved to another thread', () => {
    openReplyDock(toAlice)
    openReplyDock({ thread: { ...thread, id: 72 } })
    mockReload.mock.calls[0][0]?.onSuccess?.({
      props: { reply_draft: draft },
    } as never)

    expect(useReplyDock.getState().draft).toBeUndefined()
  })
})
