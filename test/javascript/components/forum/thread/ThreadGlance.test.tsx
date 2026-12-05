import React from 'react'
import {
  fireEvent,
  render,
  screen,
  waitFor,
  within,
} from '@testing-library/react'
import { ThreadGlance } from '@/components/forum/thread/ThreadGlance'
import type { ForumThread, ForumUser } from '@/components/forum/types'
import { useViewer } from '@/hooks/forum/use-viewer'
import { unwatchThread, updateThreadKeys } from '@/utils/forum/api'

const mockPageUpdates = {
  threadChanged: jest.fn(),
  watchChanged: jest.fn(),
}

jest.mock('@inertiajs/react', () => ({
  Link: ({ only, ...props }: { only?: string[] }) => <a {...props} />,
}))
jest.mock('@/hooks/forum/use-viewer', () => ({ useViewer: jest.fn() }))
jest.mock('@/hooks/forum/thread-page-updates', () => ({
  useThreadPageUpdates: () => mockPageUpdates,
}))
jest.mock('@/hooks/forum/use-track-exercises', () => ({
  useTrackExercises: () => [
    { slug: 'bob', title: 'Bob' },
    { slug: 'two-fer', title: 'Two Fer' },
  ],
}))
jest.mock('@/utils/forum/api', () => ({
  ...jest.requireActual('@/utils/forum/api'),
  updateThreadKeys: jest.fn(),
  watchThread: jest.fn(),
  unwatchThread: jest.fn(),
}))
jest.mock('react-hot-toast', () => ({ error: jest.fn() }))

const mockUseViewer = useViewer as jest.MockedFunction<typeof useViewer>

const user = (handle: string): ForumUser => ({
  handle,
  avatarUrl: `https://example.com/${handle}.png`,
  flair: null,
  reputation: '0',
  profileUrl: null,
})

const thread = (extra: Partial<ForumThread> = {}): ForumThread =>
  ({
    id: 7,
    slug: 'stuck-on-bob',
    title: 'Stuck on Bob',
    category: {
      id: 2,
      slug: 'using-exercism',
      path: 'using-exercism',
      name: 'Using Exercism',
      parent: null,
    },
    track: { slug: 'python', title: 'Python' },
    exercise: { slug: 'bob', title: 'Bob' },
    author: user('maria'),
    lastPoster: user('kenji'),
    postsCount: 4,
    likesCount: 9,
    viewsCount: 128,
    isResolved: true,
    isClosed: false,
    createdAt: '2026-12-03T01:00:00Z',
    lastPostedAt: '2026-12-03T02:00:00Z',
    resolutionPost: { id: 40, number: 4 },
    ...extra,
  } as ForumThread)

const viewerState = {
  likedPostIds: [],
  editablePostIds: [],
  deletablePostIds: [],
  canMarkResolution: false,
  canReply: true,
  isWatching: true,
}

const participants = [user('maria'), user('tomas'), user('kenji')]

const moderation = {
  categories: [
    {
      id: 2,
      slug: 'using-exercism',
      path: 'using-exercism',
      name: 'Using Exercism',
      description: null,
      parentId: null,
      threadsCount: 0,
      isStaffOnly: false,
      isModeratorsOnlyThreads: false,
      isTrackSpecific: true,
    },
    {
      id: 3,
      slug: 'off-topic',
      path: 'off-topic',
      name: 'Off-topic',
      description: null,
      parentId: null,
      threadsCount: 0,
      isStaffOnly: false,
      isModeratorsOnlyThreads: false,
      isTrackSpecific: false,
    },
  ],
  tracks: [
    {
      slug: 'python',
      title: 'Python',
      iconUrl: 'https://example.test/python.svg',
    },
    { slug: 'ruby', title: 'Ruby', iconUrl: 'https://example.test/ruby.svg' },
  ],
}

function chooseTrack(name: RegExp) {
  const picker = screen.getByRole('group', { name: 'Track' })
  fireEvent.click(within(picker).getByRole('button'))
  fireEvent.click(within(picker).getByRole('radio', { name }))
}

describe('ThreadGlance', () => {
  beforeEach(() => {
    jest.clearAllMocks()
    mockUseViewer.mockReturnValue({
      handle: 'iHiD',
      isOnboarded: true,
      isModerator: false,
    })
  })

  it('links the category, the track and the exercise', () => {
    render(
      <ThreadGlance
        thread={thread()}
        participants={participants}
        viewerState={viewerState}
        moderation={null}
      />
    )

    expect(
      screen.getByRole('link', { name: 'Using Exercism' })
    ).toHaveAttribute('href', '/forum/c/using-exercism')
    expect(screen.getByRole('link', { name: 'Python' })).toHaveAttribute(
      'href',
      '/forum/c/using-exercism?track=python'
    )
    expect(screen.getByRole('link', { name: 'Bob' })).toHaveAttribute(
      'href',
      '/tracks/python/exercises/bob'
    )
  })

  it('says General with no track, and leaves out the exercise row', () => {
    render(
      <ThreadGlance
        thread={thread({ track: null, exercise: null })}
        participants={participants}
        viewerState={viewerState}
        moderation={null}
      />
    )

    expect(screen.getByRole('link', { name: 'General' })).toHaveAttribute(
      'href',
      '/forum/c/using-exercism?track=general'
    )
    expect(screen.queryByText('Exercise')).toBeNull()
  })

  it('links to the resolution when the thread is resolved', () => {
    render(
      <ThreadGlance
        thread={thread()}
        participants={participants}
        viewerState={viewerState}
        moderation={null}
      />
    )

    expect(screen.getByText('Resolved')).toBeInTheDocument()
    expect(screen.getByRole('link', { name: 'Jump to it' })).toHaveAttribute(
      'href',
      '/forum/t/stuck-on-bob/7/4'
    )
  })

  it('shows the numbers and names the people for assistive technology', () => {
    render(
      <ThreadGlance
        thread={thread()}
        participants={participants}
        viewerState={viewerState}
        moderation={null}
      />
    )

    expect(screen.getByText('128')).toBeInTheDocument()
    expect(screen.getByText('9')).toBeInTheDocument()
    expect(
      screen.getByRole('list', { name: 'maria, tomas and kenji' })
    ).toBeInTheDocument()
  })

  it('has a Watch button for a signed-in user, and not for a visitor', () => {
    const { rerender } = render(
      <ThreadGlance
        thread={thread()}
        participants={participants}
        viewerState={viewerState}
        moderation={null}
      />
    )
    expect(screen.getByRole('button', { name: 'Watching' })).toHaveAttribute(
      'aria-pressed',
      'true'
    )

    mockUseViewer.mockReturnValue(null)
    rerender(
      <ThreadGlance
        thread={thread()}
        participants={participants}
        viewerState={null}
        moderation={null}
      />
    )
    expect(screen.queryByRole('button')).toBeNull()
  })

  it('unwatches with the API and updates the page', async () => {
    ;(unwatchThread as jest.Mock).mockResolvedValue(false)
    render(
      <ThreadGlance
        thread={thread()}
        participants={participants}
        viewerState={viewerState}
        moderation={null}
      />
    )

    fireEvent.click(screen.getByRole('button', { name: 'Watching' }))

    await waitFor(() =>
      expect(mockPageUpdates.watchChanged).toHaveBeenCalledWith(7, false)
    )
    expect(unwatchThread).toHaveBeenCalledWith(7)
  })

  describe('for a moderator', () => {
    beforeEach(() => {
      mockUseViewer.mockReturnValue({
        handle: 'ihid-42',
        isOnboarded: true,
        isModerator: true,
      })
    })

    const renderModerator = (current: ForumThread = thread()) =>
      render(
        <ThreadGlance
          thread={current}
          participants={participants}
          viewerState={viewerState}
          moderation={moderation}
        />
      )

    it('has a dropdown for each key, filtered by the track', () => {
      renderModerator()

      expect(screen.getByRole('group', { name: 'Category' })).toHaveTextContent(
        'Using Exercism'
      )
      expect(screen.getByRole('group', { name: 'Track' })).toHaveTextContent(
        'Python'
      )
      const exercise = screen.getByRole('group', { name: 'Exercise' })
      expect(exercise).toHaveTextContent('Bob')
      fireEvent.click(within(exercise).getByRole('button'))
      expect(
        within(exercise).getByRole('radio', { name: 'Two Fer' })
      ).toBeInTheDocument()
    })

    it('saves a change at once and shows the thread that comes back', async () => {
      const changed = thread({ track: { slug: 'ruby', title: 'Ruby' } })
      ;(updateThreadKeys as jest.Mock).mockResolvedValue({ thread: changed })
      renderModerator()

      chooseTrack(/Ruby/)

      await waitFor(() =>
        expect(mockPageUpdates.threadChanged).toHaveBeenCalledWith(changed)
      )
      expect(updateThreadKeys).toHaveBeenCalledWith(7, { trackSlug: 'ruby' })
    })

    it('clears the track with a null slug', async () => {
      ;(updateThreadKeys as jest.Mock).mockResolvedValue({ thread: thread() })
      renderModerator()

      chooseTrack(/General/)

      await waitFor(() =>
        expect(updateThreadKeys).toHaveBeenCalledWith(7, { trackSlug: null })
      )
    })

    it('moves the thread to another category', async () => {
      ;(updateThreadKeys as jest.Mock).mockResolvedValue({ thread: thread() })
      renderModerator()

      const category = screen.getByRole('group', { name: 'Category' })
      fireEvent.click(within(category).getByRole('button'))
      fireEvent.click(
        within(category).getByRole('radio', { name: 'Off-topic' })
      )

      await waitFor(() =>
        expect(updateThreadKeys).toHaveBeenCalledWith(7, { categoryId: 3 })
      )
    })

    it('closes an open thread and reopens a closed one', async () => {
      ;(updateThreadKeys as jest.Mock).mockResolvedValue({ thread: thread() })
      const { unmount } = renderModerator()

      fireEvent.click(screen.getByRole('button', { name: 'Close thread' }))
      await waitFor(() =>
        expect(updateThreadKeys).toHaveBeenLastCalledWith(7, { closed: true })
      )
      unmount()

      renderModerator(thread({ isClosed: true }))
      fireEvent.click(screen.getByRole('button', { name: 'Reopen thread' }))
      await waitFor(() =>
        expect(updateThreadKeys).toHaveBeenLastCalledWith(7, { closed: false })
      )
    })

    it('pins an unpinned thread and unpins a pinned one', async () => {
      ;(updateThreadKeys as jest.Mock).mockResolvedValue({ thread: thread() })
      const { unmount } = renderModerator(thread({ isPinned: false }))

      fireEvent.click(screen.getByRole('button', { name: 'Pin thread' }))
      await waitFor(() =>
        expect(updateThreadKeys).toHaveBeenLastCalledWith(7, { pinned: true })
      )
      unmount()

      renderModerator(thread({ isPinned: true }))
      fireEvent.click(screen.getByRole('button', { name: 'Unpin thread' }))
      await waitFor(() =>
        expect(updateThreadKeys).toHaveBeenLastCalledWith(7, { pinned: false })
      )
    })
  })
})
