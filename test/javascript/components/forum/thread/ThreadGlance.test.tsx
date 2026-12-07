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

  it('links the exercise and the category', () => {
    renderGlance()

    expect(
      screen.getByRole('link', { name: /Bob.*Python exercise/ })
    ).toHaveAttribute('href', '/tracks/python/exercises/bob')
    expect(
      screen.getByRole('link', { name: 'Using Exercism' })
    ).toHaveAttribute('href', '/forum/c/using-exercism')
  })

  it('links the track when there is no exercise', () => {
    renderGlance(thread({ exercise: null }))

    expect(
      screen.getByRole('link', { name: /Language track/ })
    ).toHaveAttribute('href', '/tracks/python')
  })

  it('links the category when there is no track', () => {
    renderGlance(thread({ track: null, exercise: null }))

    expect(
      screen.getByRole('link', { name: /Forum category/ })
    ).toHaveAttribute('href', '/forum/c/using-exercism')
    expect(screen.getByText('Category:')).toBeInTheDocument()
  })

  it('names the parent of an area', () => {
    renderGlance(
      thread({
        track: null,
        exercise: null,
        category: {
          id: 11,
          slug: 'website',
          path: 'building-exercism/website',
          name: 'Website',
          parent: {
            id: 4,
            slug: 'building-exercism',
            path: 'building-exercism',
            name: 'Building Exercism',
          },
        },
      })
    )

    expect(
      screen.getByRole('link', { name: /^Building Exercism ?Website/ })
    ).toBeInTheDocument()
  })

  it('links to the answer when the thread is solved', () => {
    const { unmount } = renderGlance()

    expect(screen.getByText('Solved')).toBeInTheDocument()
    expect(
      screen.getByRole('link', { name: 'Jump to answer' })
    ).toHaveAttribute('href', '/forum/t/stuck-on-bob/7/4')
    unmount()

    renderGlance(thread({ resolutionPost: null, isClosed: true }))
    expect(screen.getByText('Unsolved · Closed')).toBeInTheDocument()
    expect(screen.queryByRole('link', { name: 'Jump to answer' })).toBeNull()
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

  it('only says who started a thread without replies', () => {
    renderGlance(thread({ postsCount: 1 }))

    expect(screen.getAllByRole('listitem')).toHaveLength(1)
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
