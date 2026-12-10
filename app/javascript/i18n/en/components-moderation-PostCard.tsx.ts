// namespace: components/moderation/PostCard.tsx
export default {
  // For example: "Posted 3 Dec 2026, flagged 2 days ago"
  postedAndFlagged: 'Posted <posted/>, flagged <flagged/>',
  whyItWasFlagged: 'Why it was flagged',
  approve: 'Approve Post',
  reject: 'Reject Post',
  rejectTitle: 'Reject this post?',
  cancel: 'Cancel',
  disable: {
    label: 'Disable User',
    title: 'Disable {{handle}}?',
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
  },
}
