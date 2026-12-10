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
  confirmApprove:
    "Approve {{handle}}? They won't be checked again, and everyone will see what they wrote.",
  confirmDelete: 'Delete this post?',
  confirmDisable:
    "Disable {{handle}}? They won't be able to sign in, and everything they wrote will be hidden.",
  approveFailed: "We couldn't approve {{handle}}. Please try again.",
  deleteFailed: "We couldn't delete this post. Please try again.",
  decideFailed: "We couldn't save that decision. Please try again.",
  disableFailed: "We couldn't disable {{handle}}. Please try again.",
}
