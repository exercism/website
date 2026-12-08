import type { ForumThread, ThreadViewerState } from '@/components/forum/types'
import { canReplyTo, threadRef } from '@/utils/forum/replying'

const thread = {
  id: 71,
  slug: 'welcome',
  title: 'Welcome',
  author: null,
  isClosed: false,
  isDeleted: false,
  postsCount: 3,
} as unknown as ForumThread

describe('canReplyTo', () => {
  it("follows the viewer's state", () => {
    const viewerState = { canReply: false } as ThreadViewerState
    expect(canReplyTo(thread, viewerState)).toBe(false)
  })

  it('lets a signed-out visitor reply to an open thread', () => {
    expect(canReplyTo(thread, null)).toBe(true)
    expect(canReplyTo({ ...thread, isClosed: true }, null)).toBe(false)
    expect(canReplyTo({ ...thread, isDeleted: true }, null)).toBe(false)
  })
})

describe('threadRef', () => {
  it('keeps only what the reply dock needs', () => {
    expect(threadRef(thread)).toEqual({
      id: 71,
      slug: 'welcome',
      title: 'Welcome',
      author: null,
    })
  })
})
