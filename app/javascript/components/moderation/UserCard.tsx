import React, { useState } from 'react'
import { Trans } from 'react-i18next'
import { CheckIcon } from '@/components/forum/icons'
import { UserAvatar } from '@/components/user-identity/UserAvatar'
import { LocalTime } from '@/inertia/BrowserOnly'
import { useAppTranslation } from '@/i18n/useAppTranslation'
import { formatNumber } from '@/utils/format-number'
import { useModerationAction } from '@/hooks/moderation/use-moderation-action'
import { ActionButton } from './ActionButton'
import { ConfirmDialog, type Confirmation } from './ConfirmDialog'
import { ContextLink } from './ContextLink'
import { Reason } from './Reason'
import type { ReviewItem, UserToCheck } from './types'

// One user who waits for a moderator's decision. A flagged user's card is
// about one review item, which the moderator can dismiss.
export function UserCard({ user }: { user: UserToCheck }): JSX.Element {
  const { t } = useAppTranslation('components/moderation/UserCard.tsx')
  const { isRunning, run } = useModerationAction()
  const [confirmation, setConfirmation] = useState<Confirmation | null>(null)
  const { handle, links } = user
  const posts = user.contentCounts.reduce((sum, { count }) => sum + count, 0)

  return (
    <article className="c-moderation-card">
      <header>
        <UserAvatar handle={handle} />
        <div className="who">
          {links.profile ? (
            <a href={links.profile} className="handle">
              {handle}
            </a>
          ) : (
            <strong className="handle">{handle}</strong>
          )}
          {user.name ? <span className="meta">{user.name}</span> : null}
        </div>
        <span
          className={`status --${user.isInPurgatory ? 'purgatory' : 'flagged'}`}
        >
          {user.since ? (
            <Trans
              i18nKey={user.isInPurgatory ? 'inPurgatorySince' : 'flaggedSince'}
              ns="components/moderation/UserCard.tsx"
              components={{
                since: <LocalTime dateTime={user.since} format="fromNow" />,
              }}
            />
          ) : user.isInPurgatory ? (
            t('inPurgatory')
          ) : (
            t('flagged')
          )}
        </span>
      </header>

      <dl className="stats">
        <Stat
          label={t('stats.joined')}
          value={<LocalTime dateTime={user.joinedAt} format="monthYear" />}
        />
        <Stat
          label={t('stats.trust')}
          value={t(`trustLevels.${user.trustLevel}`)}
        />
        <Stat
          label={t('stats.reputation')}
          value={formatNumber(user.reputation)}
        />
        <Stat label={t('stats.posts')} value={formatNumber(posts)} />
      </dl>

      {user.reasons.map((item) => (
        <FlaggedText key={item.id} item={item} />
      ))}

      {user.recentContent.length > 0 ? (
        <details className="more">
          <summary>
            {t('otherRecentPosts', {
              count: user.recentContent.length,
              formattedCount: formatNumber(user.recentContent.length),
            })}
          </summary>
          <ul className="recent">
            {user.recentContent.map((content, index) => (
              <li key={index}>
                {/* .meta is a flex row, so the text goes in one span to keep
                    the row's gaps out of it. */}
                <div className="meta">
                  <span>
                    {content.label},{' '}
                    <LocalTime dateTime={content.createdAt} format="date" />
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
          <summary>{t('moderationHistory')}</summary>
          <ul className="history">
            {user.actions.map((action) => (
              <li key={action.id}>
                <Trans
                  i18nKey="historyEntry"
                  ns="components/moderation/UserCard.tsx"
                  values={{
                    description: action.description,
                    actor: action.actorHandle,
                  }}
                  components={{
                    date: (
                      <LocalTime dateTime={action.createdAt} format="date" />
                    ),
                  }}
                />
              </li>
            ))}
          </ul>
        </details>
      ) : null}

      <footer>
        <ActionButton
          label={t('approve.label')}
          icon={<CheckIcon />}
          tone="approve"
          disabled={isRunning}
          onClick={() =>
            setConfirmation({
              eyebrow: handle,
              title: t('approve.title'),
              description: t('approve.description'),
              confirmLabel: t('approve.label'),
              tone: 'purple',
              onConfirm: () => run(links.approve),
            })
          }
        />
        <ActionButton
          label={t('disable.label')}
          tone="danger"
          disabled={isRunning}
          onClick={() =>
            setConfirmation({
              eyebrow: handle,
              title: t('disable.title'),
              description: t('disable.description'),
              confirmLabel: t('disable.label'),
              tone: 'red',
              onConfirm: () => run(links.disable),
            })
          }
        />
        {links.dismiss ? (
          <ActionButton
            label={t('dismiss')}
            disabled={isRunning}
            onClick={() => run(links.dismiss as string)}
          />
        ) : null}
      </footer>
      <ConfirmDialog
        confirmation={confirmation}
        onClose={() => setConfirmation(null)}
      />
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
  const { t } = useAppTranslation('components/moderation/UserCard.tsx')

  return (
    <section className="trigger">
      <h3>{t('whatTriggeredTheReview')}</h3>
      <ul className="reasons">
        <Reason item={item} />
      </ul>
      <div className="what">
        <span className="context">
          {item.context ?? t('somethingTheyWrote')}
        </span>
        <span className="meta">
          {item.record ? (
            // One span, to keep the gaps of the .meta flex row out of the text
            <span>
              <Trans
                i18nKey="posted"
                ns="components/moderation/UserCard.tsx"
                components={{
                  date: (
                    <LocalTime dateTime={item.record.postedAt} format="date" />
                  ),
                }}
              />
            </span>
          ) : (
            t('blockedByClassifier')
          )}
        </span>
        <ContextLink url={item.record?.url ?? null} />
      </div>
      {item.content ? <div className="content">{item.content}</div> : null}
    </section>
  )
}
