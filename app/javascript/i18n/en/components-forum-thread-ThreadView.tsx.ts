// namespace: components/forum/thread/ThreadView.tsx
export default {
  // These stand in for a handle in "In response to …" (see Post.tsx).
  postBeingChecked: 'a post being checked',
  deletedPost: 'a deleted post',
  posts: 'Posts',
  replyToThisThread: 'Reply to this thread',
  // When the thread is deleted, or hidden from the reader, while its page is
  // open.
  goneDialog: {
    title: 'This thread has been deleted',
    description: "It's no longer on the forum, so nobody can reply to it.",
    descriptionReplying:
      "You can't reply to it any more. Anything you were writing is still in the reply box, so you can copy it.",
    backToCategory: 'Back to category',
    close: 'Close',
  },
  locked: 'This thread is locked',
  lockedForModerators:
    'This thread is locked. Only moderators can reply to it.',
}
