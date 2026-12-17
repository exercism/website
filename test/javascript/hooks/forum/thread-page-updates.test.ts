import { renderHook } from '@testing-library/react'
import {
  useThreadPageUpdates,
  hasRoomForReply,
  isThreadPage,
  withPostAdded,
  withPostChanged,
  withLikeChanged,
  withPostDeleted,
  withPostReported,
  withResolutionChanged,
  withThreadChanged,
  withWatchChanged,
} from '@/hooks/forum/thread-page-updates'
import type {
  ForumPost,
  ForumThread,
  ThreadsShowProps,
} from '@/components/forum/types'

const mockReplace = jest.fn()
const mockVisit = jest.fn()
const mockReload = jest.fn()
const mockUsePage = jest.fn()
jest.mock('@inertiajs/react', () => ({
  router: {
    replace: (...args: unknown[]) => mockReplace(...args),
    visit: (...args: unknown[]) => mockVisit(...args),
    reload: (...args: unknown[]) => mockReload(...args),
  },
  usePage: () => mockUsePage(),
}))

const post = (id: number, extra: Partial<ForumPost> = {}) =>
  ({
    id,
    number: id,
    threadId: 7,
    isResolution: false,
    ...extra,
  } as ForumPost)

const thread = (extra: Partial<ForumThread> = {}) =>
  ({
    id: 7,
    slug: 'hello',
    postsCount: 2,
    isResolved: false,
    resolutionPost: null,
    ...extra,
  } as ForumThread)

function props(extra: Partial<ThreadsShowProps> = {}) {
  return {
    thread: thread(),
    posts: {
      results: [post(1), post(2)],
      meta: { currentPage: 1, totalCount: 2, totalPages: 1, perPage: 20 },
    },
    viewerState: {
      likedPostIds: [],
      editablePostIds: [1],
      deletablePostIds: [1],
      deletingOpeningPostDeletesThread: true,
      canDeleteThread: false,
      canEditTitle: false,
      canMarkResolution: true,
      canReply: true,
      isWatching: false,
      canReport: true,
      reportedPostIds: [],
    },
    postNumber: null,
    ...extra,
  } as ThreadsShowProps & Record<string, unknown>
}

describe('isThreadPage', () => {
  it('is true for the thread page of that thread only', () => {
    expect(isThreadPage(props(), 7)).toBe(true)
    expect(isThreadPage(props(), 8)).toBe(false)
    expect(isThreadPage({ thread: thread() }, 7)).toBe(false)
  })
})

describe('hasRoomForReply', () => {
  it('is true on the last page when it is not full', () => {
    expect(hasRoomForReply(props())).toBe(true)
  })

  it('is false when the page is full', () => {
    const full = props()
    full.posts.meta.perPage = 2
    expect(hasRoomForReply(full)).toBe(false)
  })

  it('is false when this is not the last page', () => {
    const first = props()
    first.posts.meta.totalPages = 2
    expect(hasRoomForReply(first)).toBe(false)
  })

  it('is false if the page size is not known', () => {
    const unknown = props()
    delete unknown.posts.meta.perPage
    expect(hasRoomForReply(unknown)).toBe(false)
  })
})

describe('withPostAdded', () => {
  const reply = post(3)
  const result = {
    post: reply,
    thread: thread({ postsCount: 3 }),
    viewerState: {
      likedPostIds: [],
      editablePostIds: [3],
      deletablePostIds: [3],
      deletingOpeningPostDeletesThread: true,
      canDeleteThread: false,
      canEditTitle: false,
      canMarkResolution: true,
      canReply: true,
      isWatching: true,
      canReport: false,
      reportedPostIds: [],
    },
  }

  it('adds the post, the thread and what the writer can do with it', () => {
    const updated = withPostAdded(
      { ...props(), replyDraft: { contentMarkdown: 'x' } },
      result
    )

    expect(updated.posts.results.map((p) => p.id)).toEqual([1, 2, 3])
    expect(updated.posts.meta.totalCount).toBe(3)
    expect(updated.thread.postsCount).toBe(3)
    expect(updated.viewerState?.editablePostIds).toEqual([1, 3])
    expect(updated.viewerState?.deletablePostIds).toEqual([1, 3])
    expect(updated.viewerState?.isWatching).toBe(true)
    expect(updated.postNumber).toBe(3)
    expect(updated.replyDraft).toBeNull()
  })

  it('adds nothing twice if a live refresh brought the post first', () => {
    const refreshed = props({ thread: thread({ postsCount: 3 }) })
    refreshed.posts.results.push(post(3))
    refreshed.posts.meta.totalCount = 3

    const updated = withPostAdded(refreshed, result)

    expect(updated.posts.results.map((p) => p.id)).toEqual([1, 2, 3])
    expect(updated.posts.meta.totalCount).toBe(3)
    expect(updated.postNumber).toBe(3)
  })

  it('leaves out the reply draft if the page has none', () => {
    expect('replyDraft' in withPostAdded(props(), result)).toBe(false)
  })

  it('keeps a signed-out visitor’s null viewer state', () => {
    expect(
      withPostAdded(props({ viewerState: null }), result).viewerState
    ).toBeNull()
  })
})

describe('withPostChanged', () => {
  it('replaces the post and the thread, and leaves the rest', () => {
    const edited = post(2, { contentMarkdown: 'New', revisionsCount: 1 })
    const before = props()
    const changedThread = thread({ title: 'Edited' })
    const updated = withPostChanged(before, {
      post: edited,
      thread: changedThread,
    })

    expect(updated.posts.results[1]).toBe(edited)
    expect(updated.posts.results[0]).toBe(before.posts.results[0])
    expect(updated.thread).toBe(changedThread)
  })
})

describe('withPostDeleted', () => {
  const viewerState = {
    likedPostIds: [],
    editablePostIds: [1, 2],
    deletablePostIds: [1, 2],
    deletingOpeningPostDeletesThread: true,
    canDeleteThread: false,
    canEditTitle: false,
    canMarkResolution: true,
    canReply: true,
    isWatching: false,
    canReport: false,
    reportedPostIds: [],
  }

  it('removes a reply, its link from the replies to it, and what the writer could do with it', () => {
    const before = props({ viewerState })
    before.posts.results.push(post(3, { replyToPostNumber: 2 }))
    before.posts.meta.totalCount = 3
    const newThread = thread({ postsCount: 2 })

    const updated = withPostDeleted(before, 2, {
      post: null,
      thread: newThread,
    })

    expect(updated.posts.results.map(({ id }) => id)).toEqual([1, 3])
    expect(updated.posts.results[1].replyToPostNumber).toBeNull()
    expect(updated.thread).toBe(newThread)
    expect(updated.viewerState?.editablePostIds).toEqual([1])
    expect(updated.viewerState?.deletablePostIds).toEqual([1])
    expect(updated.posts.meta.totalCount).toBe(2)
  })

  it('shows the placeholder of an opening post its author deleted', () => {
    const before = props({ viewerState })
    const placeholder = post(1, { isDeleted: true, author: null })

    const updated = withPostDeleted(before, 1, {
      post: placeholder,
      thread: thread(),
    })

    expect(updated.posts.results[0]).toBe(placeholder)
    expect(updated.posts.meta.totalCount).toBe(2)
    expect(updated.viewerState?.deletablePostIds).toEqual([2])
  })

  it("stops counting the post among the moderators' posts to check", () => {
    const before = props({
      viewerState,
      moderation: { categories: [], postsToCheck: [2, 9] },
    })

    const updated = withPostDeleted(before, 2, {
      post: null,
      thread: thread(),
    })

    expect(updated.moderation?.postsToCheck).toEqual([9])
  })
})

describe('withResolutionChanged', () => {
  it('moves the resolution flag between posts and updates the thread', () => {
    const before = props()
    before.posts.results[0] = post(1, { isResolution: true })
    const updated = withResolutionChanged(before, {
      thread: thread({
        isResolved: true,
        resolutionPost: {
          id: 2,
          number: 2,
          author: null,
          excerpt: 'Use a mutex',
          markedBy: null,
        },
      }),
      posts: [
        post(1, { isResolution: false }),
        post(2, { isResolution: true }),
      ],
    })

    expect(updated.posts.results.map((p) => p.isResolution)).toEqual([
      false,
      true,
    ])
    expect(updated.thread.isResolved).toBe(true)
  })
})

describe('withThreadChanged', () => {
  it("replaces the thread and leaves the page's other props", () => {
    const before = props()
    const updated = withThreadChanged(
      before,
      thread({ track: { slug: 'ruby', title: 'Ruby', iconUrl: 'ruby.svg' } })
    )

    expect(updated.thread.track?.slug).toBe('ruby')
    expect(updated.posts).toBe(before.posts)
  })
})

describe('withPostReported', () => {
  it('replaces the post with the one the server sent back', () => {
    const page = props({
      posts: { ...props().posts, results: [post(1), post(2)] },
    })
    const reported = post(2, { likesCount: 3 })

    const changed = withPostReported(page, reported)

    expect(changed.posts.results[1]).toBe(reported)
    expect(changed.posts.results[0]).toBe(page.posts.results[0])
    expect(changed.viewerState?.reportedPostIds).toEqual([2])
  })

  it('adds the post to the reported posts once', () => {
    const once = withPostReported(props(), post(2))
    expect(once.viewerState?.reportedPostIds).toEqual([2])
    expect(
      withPostReported(once, post(2)).viewerState?.reportedPostIds
    ).toEqual([2])
  })

  it('keeps a signed-out visitor’s null viewer state', () => {
    expect(
      withPostReported(props({ viewerState: null }), post(2)).viewerState
    ).toBe(null)
  })
})

describe('withLikeChanged', () => {
  const page = props({
    thread: thread({ likesCount: 4 }),
    posts: { ...props().posts, results: [post(1, { likesCount: 1 })] },
  })

  it("changes the post's likes and the thread's total", () => {
    const liked = withLikeChanged(page, 1, true, 2)
    expect(liked.thread.likesCount).toBe(5)
    expect(liked.posts.results[0].likesCount).toBe(2)
    expect(liked.viewerState?.likedPostIds).toContain(1)

    const unliked = withLikeChanged(liked, 1, false, 1)
    expect(unliked.thread.likesCount).toBe(4)
    expect(unliked.viewerState?.likedPostIds).not.toContain(1)
  })

  it('leaves the page alone for a post on another page', () => {
    expect(withLikeChanged(page, 99, true, 2)).toBe(page)
  })
})

describe('withWatchChanged', () => {
  const result = { isWatching: true, watchersCount: 4 }

  it('sets whether the user is watching, and how many people are', () => {
    const changed = withWatchChanged(props(), result)
    expect(changed.viewerState?.isWatching).toBe(true)
    expect(changed.thread.watchersCount).toBe(4)
  })

  it('keeps a signed-out visitor’s null viewer state', () => {
    expect(
      withWatchChanged(props({ viewerState: null }), result).viewerState
    ).toBe(null)
  })
})

describe('useThreadPageUpdates postAdded', () => {
  const reply = post(3)
  const result = {
    post: reply,
    thread: thread({ postsCount: 3 }),
    viewerState: {
      likedPostIds: [],
      editablePostIds: [3],
      deletablePostIds: [3],
      deletingOpeningPostDeletesThread: true,
      canDeleteThread: false,
      canEditTitle: false,
      canMarkResolution: true,
      canReply: true,
      isWatching: true,
      canReport: false,
      reportedPostIds: [],
    },
  }

  beforeEach(() => {
    mockReplace.mockClear()
    mockVisit.mockClear()
  })

  it("replaces the page's props and URL if the reply fits on the page", () => {
    mockUsePage.mockReturnValue({ props: props() })
    const { result: hook } = renderHook(() => useThreadPageUpdates())

    hook.current.postAdded(result)

    expect(mockVisit).not.toHaveBeenCalled()
    expect(mockReplace).toHaveBeenCalledWith(
      expect.objectContaining({
        url: '/forum/t/hello/7/3',
        preserveScroll: true,
        preserveState: true,
      })
    )

    // Changing the URL drops a live refresh that is under way.
    expect(mockReload).not.toHaveBeenCalled()
    mockReplace.mock.calls[0][0].onSuccess()
    expect(mockReload).toHaveBeenCalledWith({
      only: ['thread', 'posts', 'viewerState', 'moderation'],
      preserveErrors: true,
    })
  })

  it('stays on a page that its live refresh has filled with the reply', () => {
    const refreshed = props()
    refreshed.posts.results.push(reply)
    refreshed.posts.meta.perPage = 3
    mockUsePage.mockReturnValue({ props: refreshed })
    const { result: hook } = renderHook(() => useThreadPageUpdates())

    hook.current.postAdded(result)

    expect(mockVisit).not.toHaveBeenCalled()
    expect(mockReplace).toHaveBeenCalledTimes(1)
  })

  it('visits the post if the page is full', () => {
    const full = props()
    full.posts.meta.perPage = 2
    mockUsePage.mockReturnValue({ props: full })
    const { result: hook } = renderHook(() => useThreadPageUpdates())

    hook.current.postAdded(result)

    expect(mockReplace).not.toHaveBeenCalled()
    expect(mockVisit).toHaveBeenCalledWith('/forum/t/hello/7/3')
  })
})

describe('useThreadPageUpdates deletions', () => {
  beforeEach(() => jest.clearAllMocks())

  const deletedThread = thread({
    category: {
      id: 'programming',
      slug: 'programming',
      path: 'programming',
      name: 'Programming',
    },
  })

  it('goes to the category when deleting the opening post deleted the thread', () => {
    mockUsePage.mockReturnValue({ props: props() })
    const { result: hook } = renderHook(() => useThreadPageUpdates())

    hook.current.postDeleted(1, {
      post: null,
      thread: deletedThread,
      isThreadDeleted: true,
    })

    expect(mockReplace).not.toHaveBeenCalled()
    expect(mockVisit).toHaveBeenCalledWith('/forum/programming')
  })

  it('goes to the category when a thread is deleted', () => {
    mockUsePage.mockReturnValue({ props: props() })
    const { result: hook } = renderHook(() => useThreadPageUpdates())

    hook.current.threadDeleted(deletedThread)

    expect(mockVisit).toHaveBeenCalledWith('/forum/programming')
  })
})
