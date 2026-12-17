import React, { useState } from 'react'
import { Trans } from 'react-i18next'
import { PostDialog } from '@/components/forum/common/PostDialog'
import { CheckIcon, TrashIcon, TrashLinesIcon } from '@/components/forum/icons'
import deleteStyles from '../forum/post/DeletePostModal.module.css'
import { UserAvatar } from '@/components/user-identity/UserAvatar'
import { LocalTime } from '@/inertia/BrowserOnly'
import { useModerationAction } from '@/hooks/moderation/use-moderation-action'
import { useAppTranslation } from '@/i18n/useAppTranslation'
import { ActionButton } from './ActionButton'
import { ConfirmDialog } from './ConfirmDialog'
import { ContextLink } from './ContextLink'
import { Reason } from './Reason'
import type { PostToCheck } from './types'

// One post that waits for a moderator's decision.
export function PostCard({ post }: { post: PostToCheck }): JSX.Element {
  const { t } = useAppTranslation('components/moderation/PostCard.tsx')
  const { isRunning, run } = useModerationAction()
  const rejectConsequence = {
    hidden: t('rejectConsequence.hidden'),
    deleted: t('rejectConsequence.deleted'),
    opening_post_cleared: t('rejectConsequence.openingPostCleared'),
    thread_deleted: t('rejectConsequence.threadDeleted'),
    title_restored: t('rejectConsequence.titleRestored', {
      title: post.replacedText,
    }),
  }[post.rejectConsequence]
  // A thread's new title is an edit, so the buttons name the title.
  const isTitle = post.rejectConsequence === 'title_restored'
  const approveLabel = isTitle ? t('approveTitle') : t('approve')
  const rejectLabel = isTitle ? t('rejectEditedTitle') : t('reject')
  const [confirmingReject, setConfirmingReject] = useState(false)
  const [confirmingDisable, setConfirmingDisable] = useState(false)
  const { author } = post

  return (
    <article className="c-moderation-card">
      <header>
        <UserAvatar handle={author.handle} />
        <div className="who">
          {author.links.profile ? (
            <a href={author.links.profile} className="handle">
              {author.handle}
            </a>
          ) : (
            <strong className="handle">{author.handle}</strong>
          )}
          {/* .meta is a flex row, so the sentence goes in one span to keep
              the row's gaps out of it. */}
          <span className="meta">
            <span>
              <Trans
                i18nKey="postedAndFlagged"
                ns="components/moderation/PostCard.tsx"
                components={{
                  posted: <LocalTime dateTime={post.postedAt} format="date" />,
                  flagged: (
                    <LocalTime dateTime={post.flaggedAt} format="fromNow" />
                  ),
                }}
              />
            </span>
          </span>
        </div>
        <ContextLink url={post.links.context} />
      </header>

      {/* A renamed thread's titles say what it is, below. */}
      {isTitle && post.replacedText ? null : (
        <div className="what">
          <span className="context">{post.context}</span>
        </div>
      )}
      {/* A renamed thread shows its old title, which rejecting brings back,
          above the new one. */}
      {isTitle && post.replacedText ? (
        <div className="titles">
          <p className="label">{t('oldTitle')}</p>
          <div className="content replaced">{post.replacedText}</div>
          <p className="label">{t('newTitle')}</p>
          <div className="content">{post.content}</div>
        </div>
      ) : (
        <div className="content">{post.content}</div>
      )}

      <h3>{t('whyItWasFlagged')}</h3>

      <ul className="reasons">
        {post.reasons.map((item) => (
          <Reason key={item.id} item={item} />
        ))}
      </ul>

      <footer>
        <ActionButton
          label={approveLabel}
          icon={<CheckIcon />}
          tone="approve"
          disabled={isRunning}
          onClick={() => run(post.links.approve)}
        />
        <ActionButton
          label={rejectLabel}
          icon={<TrashIcon />}
          tone="danger"
          disabled={isRunning}
          onClick={() => setConfirmingReject(true)}
        />
        <ActionButton
          label={t('disable.label')}
          tone="danger"
          disabled={isRunning}
          onClick={() => setConfirmingDisable(true)}
        />
      </footer>
      <PostDialog
        open={confirmingReject}
        icon={<TrashLinesIcon />}
        tone="red"
        title={isTitle ? t('rejectEditedTitleQuestion') : t('rejectTitle')}
        description={rejectConsequence}
        cancelLabel={t('cancel')}
        onClose={() => setConfirmingReject(false)}
        button={
          <button
            type="button"
            className={`btn-s ${deleteStyles.delete}`}
            onClick={() => {
              setConfirmingReject(false)
              run(post.links.reject)
            }}
          >
            {rejectLabel}
          </button>
        }
      />
      <ConfirmDialog
        confirmation={
          confirmingDisable
            ? {
                eyebrow: author.handle,
                title: t('disable.title'),
                description: t('disable.description'),
                confirmLabel: t('disable.label'),
                tone: 'red',
                onConfirm: () => run(post.links.disableAuthor),
              }
            : null
        }
        onClose={() => setConfirmingDisable(false)}
      />
    </article>
  )
}
