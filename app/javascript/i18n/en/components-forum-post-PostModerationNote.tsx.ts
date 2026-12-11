// namespace: components/forum/post/PostModerationNote.tsx
export default {
  forAuthor: {
    awaiting_check:
      'Only you and the moderators can see this post until it has been checked.',
    author_disabled: 'Others see this post as deleted.',
    // Only moderators get this state, so this shows on a moderator's own post.
    reported: 'This post needs checking',
  },
  // A flagged post, as its author sees it: the first part in bold.
  flaggedForAuthor: {
    title: 'This post has been flagged',
    body: '. Our moderators will check it shortly. It is hidden until then.',
  },
  forModerators: {
    awaiting_check:
      'Only its author and the moderators can see this post until it has been checked.',
    flagged: 'This post needs checking',
    author_in_purgatory: 'This post needs checking',
    author_disabled:
      'Its author is disabled, so others see this post as deleted.',
    reported: 'This post needs checking',
  },
  approve: 'Approve',
  delete: 'Delete',
  disableUser: 'Disable user',
  approveUserDialog: {
    title: 'Approve {{handle}}?',
    description:
      "They won't be checked again, and everyone will see what they wrote.",
    button: 'Approve user',
  },
  deletePost: {
    title: 'Delete this post?',
    description: "It will be removed from the thread. This can't be undone.",
    button: 'Delete post',
  },
  deleteOpeningPost: {
    title: 'Delete this post?',
    description:
      "This post starts the thread. The thread and its replies will stay, and the post will say “This post has been deleted”. This can't be undone.",
    button: 'Delete post',
  },
  deleteOpeningPostAndThread: {
    title: 'Delete this post?',
    description:
      "This post starts the thread, and nobody else has a reply that others can see, so the thread will be deleted with it. This can't be undone.",
    button: 'Delete post',
  },
  disableUserDialog: {
    title: 'Disable {{handle}}?',
    description:
      "They won't be able to sign in, and everything they wrote will be hidden.",
    button: 'Disable user',
  },
  approveFailed: "We couldn't approve {{handle}}. Please try again.",
  deleteFailed: "We couldn't delete this post. Please try again.",
  postDeleted: 'Post deleted.',
  threadDeleted: 'Thread deleted.',
  decideFailed: "We couldn't save that decision. Please try again.",
  disableFailed: "We couldn't disable {{handle}}. Please try again.",
}
