import React from 'react'
import { Avatar } from '@/components/common/Avatar'
import { fromNow } from '@/utils/time'
import { LocalTime } from '@/inertia/BrowserOnly'
import { useModerationAction } from '@/hooks/moderation/use-moderation-action'
import { ActionButton } from './ActionButton'
import { ContextLink } from './ContextLink'
import { Reason } from './Reason'
import { DATE_WIDTH, FROM_NOW_WIDTH, formatDate } from './copy'
import type { PostToCheck } from './types'

// One post that waits for a moderator's decision.
export function PostCard({ post }: { post: PostToCheck }): JSX.Element {
  const { isRunning, run } = useModerationAction()
  const { author } = post

  return (
    <article className="c-moderation-card">
      <header>
        <Avatar src={author.avatarUrl} handle={author.handle} />
        <div className="who">
          <a href={author.links.profile} className="handle">
            {author.handle}
          </a>
          {/* .meta is a flex row, so the sentence goes in one span to keep
              the row's gaps out of it. */}
          <span className="meta">
            <span>
              Posted{' '}
              <LocalTime
                dateTime={post.postedAt}
                format={formatDate}
                width={DATE_WIDTH}
              />
              , flagged{' '}
              <LocalTime
                dateTime={post.flaggedAt}
                format={fromNow}
                width={FROM_NOW_WIDTH}
              />
            </span>
          </span>
        </div>
        <ContextLink url={post.links.context} />
      </header>

      <div className="what">
        <span className="context">{post.context}</span>
      </div>
      <div className="content">{post.content}</div>

      <h3>Why it was flagged</h3>

      <ul className="reasons">
        {post.reasons.map((item) => (
          <Reason key={item.id} item={item} />
        ))}
      </ul>

      <footer>
        <ActionButton
          label="Approve Post"
          disabled={isRunning}
          onClick={() => run(post.links.approve)}
        />
        <ActionButton
          label="Reject Post"
          disabled={isRunning}
          onClick={() =>
            run(post.links.reject, { confirm: 'Reject this post?' })
          }
        />
        <ActionButton
          label="Disable User"
          disabled={isRunning}
          onClick={() =>
            run(post.links.disableAuthor, {
              confirm: `Disable ${author.handle}? They won't be able to sign in, and everything they wrote will be hidden.`,
            })
          }
        />
      </footer>
    </article>
  )
}
