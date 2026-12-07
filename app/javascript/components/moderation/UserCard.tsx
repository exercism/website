import React from 'react'
import { Avatar } from '@/components/common/Avatar'
import { fromNow } from '@/utils/time'
import { LocalTime } from '@/inertia/BrowserOnly'
import { useModerationAction } from '@/hooks/moderation/use-moderation-action'
import { ActionButton } from './ActionButton'
import { ContextLink } from './ContextLink'
import { Reason } from './Reason'
import {
  DATE_WIDTH,
  FROM_NOW_WIDTH,
  MONTH_YEAR_WIDTH,
  formatDate,
  monthYear,
  pluralize,
  trustLevelLabel,
} from './copy'
import type { ReviewItem, UserToCheck } from './types'

// One user who waits for a moderator's decision. A flagged user's card is
// about one review item, which the moderator can dismiss.
export function UserCard({ user }: { user: UserToCheck }): JSX.Element {
  const { isRunning, run } = useModerationAction()
  const { handle, links } = user
  const posts = user.contentCounts.reduce((sum, { count }) => sum + count, 0)

  return (
    <article className="c-moderation-card">
      <header>
        <Avatar src={user.avatarUrl} handle={handle} />
        <div className="who">
          <a href={links.profile} className="handle">
            {handle}
          </a>
          {user.name ? <span className="meta">{user.name}</span> : null}
        </div>
        <span
          className={`status --${user.isInPurgatory ? 'purgatory' : 'flagged'}`}
        >
          {user.isInPurgatory ? 'In purgatory' : 'Flagged'}
          {user.since ? (
            <>
              ,{' '}
              <LocalTime
                dateTime={user.since}
                format={fromNow}
                width={FROM_NOW_WIDTH}
              />
            </>
          ) : null}
        </span>
      </header>

      <dl className="stats">
        <Stat
          label="Joined"
          value={
            <LocalTime
              dateTime={user.joinedAt}
              format={monthYear}
              width={MONTH_YEAR_WIDTH}
            />
          }
        />
        <Stat label="Trust" value={trustLevelLabel(user.trustLevel)} />
        <Stat label="Reputation" value={user.reputation.toLocaleString('en')} />
        <Stat label="Posts" value={posts.toLocaleString('en')} />
      </dl>

      {user.reasons.map((item) => (
        <FlaggedText key={item.id} item={item} />
      ))}

      {user.recentContent.length > 0 ? (
        <details className="more">
          <summary>
            {pluralize(user.recentContent.length, 'other recent post')}
          </summary>
          <ul className="recent">
            {user.recentContent.map((content, index) => (
              <li key={index}>
                {/* .meta is a flex row, so the text goes in one span to keep
                    the row's gaps out of it. */}
                <div className="meta">
                  <span>
                    {content.label},{' '}
                    <LocalTime
                      dateTime={content.createdAt}
                      format={formatDate}
                      width={DATE_WIDTH}
                    />
                  </span>
                  <ContextLink url={content.url} />
                </div>
                <div className="content">{content.text}</div>
              </li>
            ))}
          </ul>
        </details>
      ) : null}

      {user.actions.length > 0 ? (
        <details className="more">
          <summary>Moderation history</summary>
          <ul className="history">
            {user.actions.map((action) => (
              <li key={action.id}>
                <LocalTime
                  dateTime={action.createdAt}
                  format={formatDate}
                  width={DATE_WIDTH}
                />
                : {action.description} by {action.actorHandle}
              </li>
            ))}
          </ul>
        </details>
      ) : null}

      <footer>
        <ActionButton
          label="Permanently Approve User"
          disabled={isRunning}
          onClick={() =>
            run(links.approve, {
              confirm: `Approve ${handle}? They won't be checked again.`,
            })
          }
        />
        <ActionButton
          label="Disable User"
          disabled={isRunning}
          onClick={() =>
            run(links.disable, {
              confirm: `Disable ${handle}? They won't be able to sign in.`,
            })
          }
        />
        {links.dismiss ? (
          <ActionButton
            label="Dismiss Flag"
            disabled={isRunning}
            onClick={() => run(links.dismiss as string)}
          />
        ) : null}
      </footer>
    </article>
  )
}

function Stat({
  label,
  value,
}: {
  label: string
  value: React.ReactNode
}): JSX.Element {
  return (
    <div>
      <dt>{label}</dt>
      <dd>{value}</dd>
    </div>
  )
}

// What got the user here: the reason, then what the content was and its text.
function FlaggedText({ item }: { item: ReviewItem }): JSX.Element {
  return (
    <section className="trigger">
      <h3>What triggered the review</h3>
      <ul className="reasons">
        <Reason item={item} />
      </ul>
      <div className="what">
        <span className="context">
          {item.context ?? 'Something they wrote'}
        </span>
        <span className="meta">
          {item.record ? (
            // One span, to keep the gaps of the .meta flex row out of the text
            <span>
              Posted{' '}
              <LocalTime
                dateTime={item.record.postedAt}
                format={formatDate}
                width={DATE_WIDTH}
              />
            </span>
          ) : (
            'Blocked from sending by our classifier.'
          )}
        </span>
        <ContextLink url={item.record?.url ?? null} />
      </div>
      {item.content ? <div className="content">{item.content}</div> : null}
    </section>
  )
}
