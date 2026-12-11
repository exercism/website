// namespace: components/forum/post/DeletePostButton.tsx
export default {
  delete: 'Delete',
  deleteFailed: "We couldn't delete that. Please try again.",
  postDeleted: 'Post deleted.',
  threadDeleted: 'Thread deleted.',
  reply: {
    title: 'Delete this post?',
    description:
      'This will remove the post from the thread. It cannot be undone.',
    button: 'Delete post',
  },
  openingPost: {
    title: 'Delete this post?',
    description:
      "The thread and its replies will stay, and your post will say “This post has been deleted”. This can't be undone.",
    button: 'Delete post',
  },
  thread: {
    title: 'Delete this thread?',
    description:
      "Deleting the opening post deletes the whole thread. This can't be undone.",
    button: 'Delete thread',
  },
  threadWithReplies: {
    title: 'Delete this thread?',
    description:
      "Deleting the opening post deletes the whole thread. All of its replies will be deleted too. This can't be undone.",
    button: 'Delete thread and replies',
  },
  othersOpeningPost: {
    title: 'Delete this post?',
    description:
      "The thread and its replies will stay, and the post will say “This post has been deleted”. This can't be undone.",
    button: 'Delete post',
  },
  othersOpeningPostDeletesThread: {
    title: 'Delete this post?',
    description:
      "Nobody else has a reply that others can see, so the thread will be deleted with it. This can't be undone.",
    button: 'Delete post',
  },
}
