import type { ForumThread, ThreadViewerState } from '@/components/forum/types'
import { canReplyTo, threadRef } from '@/utils/forum/replying'

const thread = {
  id: 71,
  slug: 'welcome',
  title: 'Welcome',
  author: null,
  isLocked: false,
  postsCount: 3,
} as unknown as ForumThread

describe('canReplyTo', () => {
  it("follows the viewer's state", () => {
    const viewerState = { canReply: false } as ThreadViewerState
    expect(canReplyTo(viewerState)).toBe(false)
  })

  it('stops a signed-out visitor replying', () => {
    expect(canReplyTo(null)).toBe(false)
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
