import React from 'react'
import { PageHead, type PageMeta } from '@/inertia/PageHead'
import { ModerationLayout } from '@/components/moderation/ModerationLayout'
import { PostCard } from '@/components/moderation/PostCard'
import { Queue } from '@/components/moderation/Queue'
import type { PostToCheck } from '@/components/moderation/types'

type Props = { posts: PostToCheck[]; meta: PageMeta }

export default function Index({ posts, meta }: Props): JSX.Element {
  return (
    <>
      <PageHead meta={meta} />
      <h1>Posts to check</h1>
      <p className="intro">
        These posts were flagged by our classifier or reported. Approve a post
        if it&apos;s fine. It stays visible and its reports are dismissed.
        Reject it if it breaks the rules. A rejected forum post is deleted, and
        rejecting a thread&apos;s opening post deletes the whole thread. Other
        rejected posts are seen only by staff.
      </p>

      <Queue
        items={posts}
        itemKey={(post) => post.id}
        noun="post"
        emptyText="No posts need checking."
      >
        {(post) => <PostCard post={post} />}
      </Queue>
    </>
  )
}

Index.layout = ModerationLayout
