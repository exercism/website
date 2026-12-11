// namespace: components/moderation/UserCard.tsx
export default {
  inPurgatory: 'In purgatory',
  flagged: 'Flagged',
  // For example: "In purgatory, 3 days ago"
  inPurgatorySince: 'In purgatory, <since/>',
  flaggedSince: 'Flagged, <since/>',
  stats: {
    joined: 'Joined',
    trust: 'Trust',
    reputation: 'Reputation',
    posts: 'Posts',
  },
  trustLevels: {
    untrusted: 'Untrusted',
    maturing: 'Maturing',
    trusted: 'Trusted',
  },
  otherRecentPosts_one: '{{formattedCount}} other recent post',
  otherRecentPosts_other: '{{formattedCount}} other recent posts',
  moderationHistory: 'Moderation history',
  // For example: "3 Dec 2026: Disabled by alice"
  historyEntry: '<date/>: {{description}} by {{actor}}',
  approve: {
    label: 'Permanently approve user',
    title: 'Approve {{handle}}?',
    description: "They won't be checked again.",
  },
  disable: {
    label: 'Disable user',
    title: 'Disable {{handle}}?',
    description:
      "They won't be able to sign in, and everything they wrote will be hidden.",
  },
  dismiss: 'Dismiss Flag',
  whatTriggeredTheReview: 'What triggered the review',
  somethingTheyWrote: 'Something they wrote',
  posted: 'Posted <date/>',
  blockedByClassifier: 'Blocked from sending by our classifier.',
}
