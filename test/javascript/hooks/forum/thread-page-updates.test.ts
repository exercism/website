import { renderHook } from '@testing-library/react'
import {
  useThreadPageUpdates,
  hasRoomForReply,
  isThreadPage,
  withPostAdded,
  withPostChanged,
  withPostDeleted,
  withResolutionChanged,
} from '@/hooks/forum/thread-page-updates'
import type {
  ForumPost,
  ForumThread,
  ThreadsShowProps,
} from '@/components/forum/types'

const mockReplace = jest.fn()
const mockVisit = jest.fn()
const mockUsePage = jest.fn()
jest.mock('@inertiajs/react', () => ({
  router: {
    replace: (...args: unknown[]) => mockReplace(...args),
    visit: (...args: unknown[]) => mockVisit(...args),
  },
  usePage: () => mockUsePage(),
}))

const post = (id: number, extra: Partial<ForumPost> = {}) =>
  ({
    id,
    number: id,
    thread_id: 7,
    is_resolution: false,
    ...extra,
  } as ForumPost)

const thread = (extra: Partial<ForumThread> = {}) =>
  ({
    id: 7,
    slug: 'hello',
    posts_count: 2,
    is_resolved: false,
    resolution_post: null,
    ...extra,
  } as ForumThread)

function props(extra: Partial<ThreadsShowProps> = {}) {
  return {
    thread: thread(),
    posts: {
      results: [post(1), post(2)],
      meta: { current_page: 1, total_count: 2, total_pages: 1, per_page: 20 },
    },
    viewer_state: {
      liked_post_ids: [],
      editable_post_ids: [1],
      deletable_post_ids: [1],
      can_mark_resolution: true,
    },
    parent_category: null,
    post_number: null,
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
    full.posts.meta.per_page = 2
    expect(hasRoomForReply(full)).toBe(false)
  })

  it('is false when this is not the last page', () => {
    const first = props()
    first.posts.meta.total_pages = 2
    expect(hasRoomForReply(first)).toBe(false)
  })

  it('is false if the page size is not known', () => {
    const unknown = props()
    delete unknown.posts.meta.per_page
    expect(hasRoomForReply(unknown)).toBe(false)
  })
})

describe('withPostAdded', () => {
  const reply = post(3)
  const result = {
    post: reply,
    thread: thread({ posts_count: 3 }),
    viewer_state: {
      liked_post_ids: [],
      editable_post_ids: [3],
      deletable_post_ids: [3],
      can_mark_resolution: true,
    },
  }

  it('adds the post, the thread and what the writer can do with it', () => {
    const updated = withPostAdded(
      { ...props(), reply_draft: { content_markdown: 'x' } },
      result
    )

    expect(updated.posts.results.map((p) => p.id)).toEqual([1, 2, 3])
    expect(updated.posts.meta.total_count).toBe(3)
    expect(updated.thread.posts_count).toBe(3)
    expect(updated.viewer_state?.editable_post_ids).toEqual([1, 3])
    expect(updated.viewer_state?.deletable_post_ids).toEqual([1, 3])
    expect(updated.post_number).toBe(3)
    expect(updated.reply_draft).toBeNull()
  })

  it('leaves out the reply draft if the page has none', () => {
    expect('reply_draft' in withPostAdded(props(), result)).toBe(false)
  })

  it('keeps a signed-out visitor’s null viewer state', () => {
    expect(
      withPostAdded(props({ viewer_state: null }), result).viewer_state
    ).toBeNull()
  })
})

describe('withPostChanged', () => {
  it('replaces the post and leaves the rest', () => {
    const edited = post(2, { content_markdown: 'New', revisions_count: 1 })
    const before = props()
    const updated = withPostChanged(before, edited)

    expect(updated.posts.results[1]).toBe(edited)
    expect(updated.posts.results[0]).toBe(before.posts.results[0])
    expect(updated.thread).toBe(before.thread)
  })
})

describe('withPostDeleted', () => {
  it('shows the placeholder and takes away what the writer could do with the post', () => {
    const before = props({
      viewer_state: {
        liked_post_ids: [],
        editable_post_ids: [1, 2],
        deletable_post_ids: [1, 2],
        can_mark_resolution: true,
      },
    })
    const placeholder = post(2, { is_deleted: true, author: null })
    const newThread = thread({ posts_count: 1 })

    const updated = withPostDeleted(before, {
      post: placeholder,
      thread: newThread,
    })

    expect(updated.posts.results[1]).toBe(placeholder)
    expect(updated.thread).toBe(newThread)
    expect(updated.viewer_state?.editable_post_ids).toEqual([1])
    expect(updated.viewer_state?.deletable_post_ids).toEqual([1])
    expect(updated.posts.meta.total_count).toBe(2)
  })
})

describe('withResolutionChanged', () => {
  it('moves the resolution flag between posts and updates the thread', () => {
    const before = props()
    before.posts.results[0] = post(1, { is_resolution: true })
    const updated = withResolutionChanged(before, {
      thread: thread({
        is_resolved: true,
        resolution_post: { id: 2, number: 2 },
      }),
      posts: [
        post(1, { is_resolution: false }),
        post(2, { is_resolution: true }),
      ],
    })

    expect(updated.posts.results.map((p) => p.is_resolution)).toEqual([
      false,
      true,
    ])
    expect(updated.thread.is_resolved).toBe(true)
  })
})

describe('useThreadPageUpdates postAdded', () => {
  const reply = post(3)
  const result = {
    post: reply,
    thread: thread({ posts_count: 3 }),
    viewer_state: {
      liked_post_ids: [],
      editable_post_ids: [3],
      deletable_post_ids: [3],
      can_mark_resolution: true,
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
  })

  it('visits the post if the page is full', () => {
    const full = props()
    full.posts.meta.per_page = 2
    mockUsePage.mockReturnValue({ props: full })
    const { result: hook } = renderHook(() => useThreadPageUpdates())

    hook.current.postAdded(result)

    expect(mockReplace).not.toHaveBeenCalled()
    expect(mockVisit).toHaveBeenCalledWith('/forum/t/hello/7/3')
  })
})
