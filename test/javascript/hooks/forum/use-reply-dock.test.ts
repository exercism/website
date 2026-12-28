import { router } from '@inertiajs/react'
import { openReplyDock, useReplyDock } from '@/hooks/forum/use-reply-dock'

jest.mock('@inertiajs/react', () => ({ router: { reload: jest.fn() } }))

const mockReload = router.reload as jest.MockedFunction<typeof router.reload>
const thread = { id: 71, slug: 'welcome', title: 'Welcome' }
const toAlice = { thread, replyTo: { id: 9, number: 6, handle: 'alice' } }
const toBob = { thread, replyTo: { id: 4, number: 4, handle: 'bob' } }
const draft = { contentMarkdown: 'Half written' }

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
    openReplyDock(toBob, { markdown: '> one' })
    const first = useReplyDock.getState().quote
    openReplyDock(toBob, { markdown: '> one' })

    expect(useReplyDock.getState().target).toEqual(toAlice)
    expect(useReplyDock.getState().quote?.markdown).toBe('> one')
    expect(useReplyDock.getState().quote?.id).not.toBe(first?.id)
  })

  it('opens on the quoted post when it was closed', () => {
    openReplyDock(toBob, { markdown: '> one' })

    expect(useReplyDock.getState().target).toEqual(toBob)
  })

  it('loads the draft once for each thread', () => {
    openReplyDock(toAlice)
    expect(useReplyDock.getState().draft).toBeUndefined()

    answer({ replyDraft: draft })
    openReplyDock(toBob)

    expect(mockReload).toHaveBeenCalledTimes(1)
    expect(mockReload).toHaveBeenCalledWith(
      expect.objectContaining({ only: ['reply_draft'] })
    )
    expect(useReplyDock.getState().draft).toEqual(draft)
  })

  it('has no draft when there is none, or when it fails to load', () => {
    openReplyDock(toAlice)
    answer({ replyDraft: null })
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
      props: { replyDraft: draft },
    } as never)

    expect(useReplyDock.getState().draft).toBeUndefined()
  })

  it('brings a minimised dock back for another post or a quote', () => {
    openReplyDock(toAlice)
    useReplyDock.setState({ isMinimised: true })
    openReplyDock(toBob)
    expect(useReplyDock.getState().isMinimised).toBe(false)

    useReplyDock.setState({ isMinimised: true })
    openReplyDock(toBob, { markdown: '> one' })
    expect(useReplyDock.getState().isMinimised).toBe(false)
  })

  it('opens in full after it was closed while minimised', () => {
    openReplyDock(toAlice)
    useReplyDock.setState({ isMinimised: true })
    useReplyDock.getState().close()

    expect(useReplyDock.getState().isMinimised).toBe(false)
  })

  describe('with a post being edited', () => {
    const edit = { id: 9, number: 6, initialMarkdown: 'Hello' }

    it('has no draft to load, and replying afterwards loads one', () => {
      openReplyDock({ thread, edit })
      expect(useReplyDock.getState().draft).toBeNull()
      expect(mockReload).not.toHaveBeenCalled()

      openReplyDock(toBob)
      expect(useReplyDock.getState().draft).toBeUndefined()
      expect(mockReload).toHaveBeenCalledTimes(1)
    })

    it('asks before unsaved changes are lost', () => {
      openReplyDock({ thread, edit })
      useReplyDock.setState({ hasUnsavedEdit: true })

      openReplyDock(toBob)
      expect(useReplyDock.getState().target?.edit).toEqual(edit)
      const discard = useReplyDock.getState().pendingDiscard
      expect(discard).not.toBeNull()

      // ReplyDock's dialog clears the question, then carries on.
      useReplyDock.setState({ pendingDiscard: null, hasUnsavedEdit: false })
      discard?.()
      expect(useReplyDock.getState().target).toEqual(toBob)
      expect(useReplyDock.getState().hasUnsavedEdit).toBe(false)
    })

    it('keeps its unsaved changes when Edit is pressed on it again', () => {
      openReplyDock({ thread, edit })
      useReplyDock.setState({ hasUnsavedEdit: true })

      openReplyDock({ thread, edit })

      expect(useReplyDock.getState().pendingDiscard).toBeNull()
      expect(useReplyDock.getState().hasUnsavedEdit).toBe(true)
    })

    it('comes back when it is minimised and Edit is pressed on it again', () => {
      openReplyDock({ thread, edit })
      useReplyDock.setState({ hasUnsavedEdit: true, isMinimised: true })

      openReplyDock({ thread, edit })

      expect(useReplyDock.getState().isMinimised).toBe(false)
      expect(useReplyDock.getState().hasUnsavedEdit).toBe(true)
    })

    it('stays minimised while it asks about unsaved changes', () => {
      openReplyDock({ thread, edit })
      useReplyDock.setState({ hasUnsavedEdit: true, isMinimised: true })

      openReplyDock(toBob)

      expect(useReplyDock.getState().pendingDiscard).not.toBeNull()
      expect(useReplyDock.getState().isMinimised).toBe(true)
    })

    it('adds a quote to it without asking', () => {
      openReplyDock({ thread, edit })
      useReplyDock.setState({ hasUnsavedEdit: true })

      openReplyDock(toBob, { markdown: '> one' })

      expect(useReplyDock.getState().pendingDiscard).toBeNull()
      expect(useReplyDock.getState().target?.edit).toEqual(edit)
      expect(useReplyDock.getState().quote?.markdown).toBe('> one')
    })
  })
})
