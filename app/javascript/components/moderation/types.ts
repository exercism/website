// The props built by the serializers in app/serializers/moderation.

export type Reporter = {
  handle: string
  numReports: number | null
  numDismissedReports: number | null
  // Null when they have no public profile, so the handle shows as bold text.
  links: { profile: string | null }
}

// One reason a moderator needs to look at a user or a post.
export type ReviewItem = {
  id: number
  source: 'jev' | 'report' | 'system'
  reason: string | null
  flaggedQuestion: string | null
  score: number | null
  // The text as it was when flagged.
  content: string | null
  // What the text was, such as "Mentoring post to bob on Ruby: Two Fer".
  context: string | null
  // The saved record that caused the item. A mentor's first reply is flagged
  // before it is saved, so it has none.
  record: { label: string; url: string | null; postedAt: string } | null
  reporter: Reporter | null
  createdAt: string
}

export type PostToCheck = {
  id: number
  label: string
  context: string
  postedAt: string
  content: string | null
  flaggedAt: string
  // What rejecting will do, which Reject's confirmation says
  // (Moderatable#moderation_reject_consequence).
  rejectConsequence:
    | 'hidden'
    | 'deleted'
    | 'opening_post_cleared'
    | 'thread_deleted'
    | 'title_restored'
  // What rejecting an edit puts back, such as a thread's old title.
  replacedText: string | null
  author: {
    handle: string
    avatarUrl: string
    // Null when they have no public profile, so the handle shows as bold text.
    links: { profile: string | null }
  }
  reasons: ReviewItem[]
  links: {
    context: string | null
    approve: string
    reject: string
    disableAuthor: string
  }
}

export type TrustLevel = 'untrusted' | 'maturing' | 'trusted'

export type ModerationAction = {
  id: number
  description: string
  actorHandle: string
  userHandle: string
  reason: string | null
  createdAt: string
}

export type RecentContent = {
  label: string
  text: string
  createdAt: string
  url: string | null
}

export type UserToCheck = {
  handle: string
  name: string | null
  avatarUrl: string
  isInPurgatory: boolean
  since: string | null
  joinedAt: string
  trustLevel: TrustLevel
  reputation: number
  contentCounts: { label: string; count: number }[]
  reasons: ReviewItem[]
  actions: ModerationAction[]
  recentContent: RecentContent[]
  // Only a flagged user's card has a dismiss link.
  links: {
    // Null when they have no public profile, so the handle shows as bold text.
    profile: string | null
    approve: string
    disable: string
    dismiss: string | null
  }
}

export type DisabledUser = {
  handle: string
  name: string
  latestActionAt: string | null
  // Null when they have no public profile, so the handle shows as bold text.
  links: { profile: string | null; enable: string }
}

export type BlockedDomain = {
  id: number
  domain: string
  blockedAt: string
  links: { remove: string }
}
