import React from 'react'
import {
  fireEvent,
  render,
  screen,
  waitFor,
  within,
} from '@testing-library/react'
import { ThreadGlance } from '@/components/forum/thread/ThreadGlance'
import type {
  ForumPost,
  ForumThread,
  ForumUser,
} from '@/components/forum/types'
import { updateThreadKeys } from '@/utils/forum/api'

const mockPageUpdates = {
  threadChanged: jest.fn(),
}

jest.mock('@inertiajs/react', () => ({
  Link: ({ only, ...props }: { only?: string[] }) => <a {...props} />,
}))
jest.mock('@/hooks/forum/thread-page-updates', () => ({
  useThreadPageUpdates: () => mockPageUpdates,
}))
jest.mock('@/hooks/forum/use-forum-tracks', () => ({
  useForumTracks: () => mockTracks,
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
}))
jest.mock('react-hot-toast', () => ({ error: jest.fn(), success: jest.fn() }))

const user = (handle: string): ForumUser => ({
  handle,
  avatarUrl: `https://example.com/${handle}.png`,
  flairs: [],
  reputation: 0,
  profileUrl: null,
})

const thread = (extra: Partial<ForumThread> = {}): ForumThread =>
  ({
    id: 7,
    slug: 'stuck-on-bob',
    title: 'Stuck on Bob',
    titleHtml: 'Stuck on Bob',
    category: {
      id: 'programming',
      slug: 'programming',
      path: 'programming',
      name: 'Programming',
      isTrackSpecific: true,
      isLocaleSpecific: false,
      parent: null,
    },
    track: {
      slug: 'python',
      title: 'Python',
      iconUrl: 'https://example.test/python.svg',
    },
    exercise: {
      slug: 'bob',
      title: 'Bob',
      iconUrl: 'https://example.test/bob.svg',
      url: '/tracks/python/exercises/bob',
    },
    author: user('maria'),
    lastPoster: user('kenji'),
    isLastPostReply: true,
    postsCount: 4,
    likesCount: 9,
    viewsCount: 128,
    isResolved: true,
    isLocked: false,
    createdAt: '2026-12-03T01:00:00Z',
    lastPostedAt: '2026-12-03T02:00:00Z',
    resolutionPost: { id: 40, number: 4 },
    ...extra,
  } as ForumThread)

const viewerState = {
  likedPostIds: [],
  editablePostIds: [],
  deletablePostIds: [],
  deletingOpeningPostDeletesThread: true,
  canDeleteThread: false,
  canEditTitle: false,
  canMarkResolution: false,
  canReply: true,
  isWatching: true,
  canReport: false,
  reportedPostIds: [],
}

const moderation = {
  categories: [
    {
      id: 'programming',
      slug: 'programming',
      path: 'programming',
      name: 'Programming',
      description: null,
      parentId: null,
      threadsCount: 0,
      audience: 'everyone' as const,
      isModeratorsOnlyThreads: false,
      isTrackSpecific: true,
      isLocaleSpecific: false,
    },
    {
      id: 'off_topic',
      slug: 'off-topic',
      path: 'off-topic',
      name: 'Off-topic',
      description: null,
      parentId: null,
      threadsCount: 0,
      audience: 'everyone' as const,
      isModeratorsOnlyThreads: false,
      isTrackSpecific: false,
      isLocaleSpecific: false,
    },
  ],
  postsToCheck: [] as number[],
}
const mockTracks = [
  {
    slug: 'python',
    title: 'Python',
    iconUrl: 'https://example.test/python.svg',
  },
  { slug: 'ruby', title: 'Ruby', iconUrl: 'https://example.test/ruby.svg' },
]

function chooseTrack(name: RegExp) {
  const picker = screen.getByRole('group', { name: 'Track' })
  fireEvent.click(within(picker).getByRole('button'))
  fireEvent.click(within(picker).getByRole('radio', { name }))
}

describe('ThreadGlance', () => {
  beforeEach(() => {
    jest.clearAllMocks()
  })

  const renderGlance = (
    current: ForumThread = thread(),
    props: Partial<React.ComponentProps<typeof ThreadGlance>> = {}
  ) =>
    render(
      <ThreadGlance
        thread={current}
        viewerState={viewerState}
        moderation={null}
        {...props}
      />
    )

  it('links the exercise', () => {
    renderGlance()

    expect(
      screen.getByRole('link', { name: /Bob.*Python exercise/ })
    ).toHaveAttribute('href', '/tracks/python/exercises/bob')
  })

  it('has no exercise link, but names the track, without an exercise', () => {
    renderGlance(thread({ exercise: null }))

    expect(screen.queryByRole('link', { name: /Open/ })).toBeNull()
    expect(screen.getByRole('link', { name: 'Python' })).toHaveAttribute(
      'href',
      '/forum/programming/python'
    )
  })

  it('says whether the thread is resolved, and whether it is locked', () => {
    const { unmount } = renderGlance()
    expect(screen.getByText('Resolved')).toBeInTheDocument()
    expect(
      screen.queryByRole('img', { name: 'This thread is locked' })
    ).toBeNull()
    unmount()

    renderGlance(thread({ resolutionPost: null, isLocked: true }))
    expect(screen.getByText('Unresolved')).toBeInTheDocument()
    expect(
      screen.getByRole('img', { name: 'This thread is locked' })
    ).toBeInTheDocument()
  })

  it('shows the numbers', () => {
    renderGlance()

    expect(screen.getByText('128')).toBeInTheDocument()
    expect(screen.getByText('9')).toBeInTheDocument()
  })

  it('tells how the thread went', () => {
    const posts = ['maria', 'tomas', 'tomas', 'kenji'].map(
      (handle, index) =>
        ({
          id: index,
          number: index + 1,
          author: user(handle),
          isDeleted: false,
        } as ForumPost)
    )
    const { unmount } = renderGlance(thread(), { allPosts: posts })

    expect(screen.getByText('maria')).toBeInTheDocument()
    expect(screen.getByText('2 replies from 1 person')).toBeInTheDocument()
    expect(screen.getByText('kenji')).toBeInTheDocument()
    unmount()

    renderGlance()
    expect(screen.getByText('2 more replies')).toBeInTheDocument()
  })

  it('names nobody as the starter when the server leaves the author out', () => {
    renderGlance(thread({ author: null, postsCount: 1 }))

    expect(screen.getByText('Thread started')).toBeInTheDocument()
    expect(screen.queryByText(/Deleted user/)).not.toBeInTheDocument()
  })

  it('only says who started a thread without replies', () => {
    renderGlance(thread({ postsCount: 1 }))

    expect(screen.getAllByRole('listitem')).toHaveLength(1)
  })

  it('says nobody replied while the last post is still the opening post', () => {
    renderGlance(
      thread({
        postsCount: 2,
        lastPoster: user('maria'),
        isLastPostReply: false,
      })
    )

    expect(screen.getAllByRole('listitem')).toHaveLength(1)
    expect(screen.queryByText(/replied/)).not.toBeInTheDocument()
  })

  it('says the starter replied when their reply is the last post', () => {
    renderGlance(
      thread({
        postsCount: 2,
        lastPoster: user('maria'),
        isLastPostReply: true,
      })
    )

    expect(screen.getAllByRole('listitem')).toHaveLength(2)
    expect(screen.getAllByText('maria')).toHaveLength(2)
  })

  describe('for a moderator', () => {
    const renderModerator = (current: ForumThread = thread()) =>
      render(
        <ThreadGlance
          thread={current}
          viewerState={viewerState}
          moderation={moderation}
        />
      )

    it('has a dropdown for each key, filtered by the track', () => {
      renderModerator()

      expect(screen.getByRole('group', { name: 'Category' })).toHaveTextContent(
        'Programming'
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
      const changed = thread({ track: mockTracks[1] })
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

      chooseTrack(/No track/)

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
        expect(updateThreadKeys).toHaveBeenCalledWith(7, {
          categoryId: 'off_topic',
        })
      )
    })

    it('locks an open thread and unlocks a locked one', async () => {
      ;(updateThreadKeys as jest.Mock).mockResolvedValue({ thread: thread() })
      const { unmount } = renderModerator()

      fireEvent.click(screen.getByRole('switch', { name: 'Locked' }))
      await waitFor(() =>
        expect(updateThreadKeys).toHaveBeenLastCalledWith(7, { locked: true })
      )
      unmount()

      renderModerator(thread({ isLocked: true }))
      expect(screen.getByRole('switch', { name: 'Locked' })).toBeChecked()
      fireEvent.click(screen.getByRole('switch', { name: 'Locked' }))
      await waitFor(() =>
        expect(updateThreadKeys).toHaveBeenLastCalledWith(7, { locked: false })
      )
    })

    it('pins an unpinned thread and unpins a pinned one', async () => {
      ;(updateThreadKeys as jest.Mock).mockResolvedValue({ thread: thread() })
      const { unmount } = renderModerator(thread({ isPinned: false }))

      fireEvent.click(screen.getByRole('switch', { name: 'Pinned' }))
      await waitFor(() =>
        expect(updateThreadKeys).toHaveBeenLastCalledWith(7, { pinned: true })
      )
      unmount()

      renderModerator(thread({ isPinned: true }))
      fireEvent.click(screen.getByRole('switch', { name: 'Pinned' }))
      await waitFor(() =>
        expect(updateThreadKeys).toHaveBeenLastCalledWith(7, { pinned: false })
      )
    })

    it('disables only the switch that is saving', async () => {
      let finish: (value: { thread: ForumThread }) => void = () => {}
      ;(updateThreadKeys as jest.Mock).mockReturnValue(
        new Promise((resolve) => (finish = resolve))
      )
      renderModerator(thread({ isPinned: false }))

      fireEvent.click(screen.getByRole('switch', { name: 'Pinned' }))

      expect(screen.getByRole('switch', { name: 'Pinned' })).toBeDisabled()
      expect(screen.getByRole('switch', { name: 'Locked' })).toBeEnabled()
      for (const name of ['Category', 'Track', 'Exercise']) {
        expect(
          within(screen.getByRole('group', { name })).getByRole('button')
        ).toBeEnabled()
      }

      finish({ thread: thread({ isPinned: true }) })
      await waitFor(() =>
        expect(screen.getByRole('switch', { name: 'Pinned' })).toBeEnabled()
      )
    })

    describe('posts that need checking', () => {
      it("counts the thread's posts that need checking", () => {
        render(
          <ThreadGlance
            thread={thread()}
            viewerState={viewerState}
            moderation={{ ...moderation, postsToCheck: [2, 4, 31] }}
          />
        )

        expect(screen.getByRole('status')).toHaveTextContent(
          '3 posts have been flagged'
        )
      })

      it('says nothing when none need checking', () => {
        render(
          <ThreadGlance
            thread={thread()}
            viewerState={viewerState}
            moderation={moderation}
          />
        )

        expect(screen.queryByText(/been flagged/)).not.toBeInTheDocument()
      })
    })
  })
})
