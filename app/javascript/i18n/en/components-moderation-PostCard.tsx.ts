// namespace: components/moderation/PostCard.tsx
export default {
  // For example: "Posted 3 Dec 2026, flagged 2 days ago"
  postedAndFlagged: 'Posted <posted/>, flagged <flagged/>',
  whyItWasFlagged: 'Why it was flagged',
  approve: 'Approve post',
  reject: 'Reject post',
  rejectTitle: 'Reject this post?',
  approveTitle: 'Approve title',
  rejectEditedTitle: 'Reject title',
  rejectEditedTitleQuestion: 'Reject this title?',
  oldTitle: 'Old title',
  newTitle: 'New title',
  cancel: 'Cancel',
  disable: {
    label: 'Disable user',
    title: 'Disable this user?',
    description:
      "They won't be able to sign in, and everything they wrote will be hidden.",
  },
  rejectConsequence: {
    hidden: 'Only staff will see it.',
    deleted: "It will be deleted. This can't be undone.",
    openingPostCleared:
      "This is the opening post. The replies will stay, and it will say “This post has been deleted”. This can't be undone.",
    threadDeleted:
      "Nobody else has replied to this opening post, so the whole thread will be deleted. This can't be undone.",
    titleRestored: 'The thread will go back to its old title, “{{title}}”.',
  },
}
