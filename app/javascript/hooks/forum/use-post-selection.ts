import { create } from 'zustand'

interface PostSelection {
  // The thread whose posts a moderator is choosing, or null when nobody is.
  threadId: number | null
  // The chosen posts' ids, in the order they were chosen.
  postIds: number[]
  start: (threadId: number) => void
  toggle: (postId: number) => void
  stop: () => void
}

/**
 * The posts a moderator has chosen to move to another thread. The Move posts
 * button in the moderators' box starts choosing, each post gets a checkbox, and
 * the bar at the bottom of the screen moves them.
 */
export const usePostSelection = create<PostSelection>()((set) => ({
  threadId: null,
  postIds: [],
  start: (threadId) => set({ threadId, postIds: [] }),
  toggle: (postId) =>
    set(({ postIds }) => ({
      postIds: postIds.includes(postId)
        ? postIds.filter((id) => id !== postId)
        : [...postIds, postId],
    })),
  stop: () => set({ threadId: null, postIds: [] }),
}))
