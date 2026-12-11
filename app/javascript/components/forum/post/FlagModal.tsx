import React, { useState, type FormEvent } from 'react'
import type { ForumPost } from '@/components/forum/types'
import { useForumWrite } from '@/hooks/forum/use-forum-write'
import { reportPost } from '@/utils/forum/api'
import i18n from '@/i18n/i18n'
import { useAppTranslation } from '@/i18n/useAppTranslation'
import { PostDialog } from '../common/PostDialog'
import { FlagIcon } from '../icons'
import styles from './FlagModal.module.css'

const REASONS = ['spam', 'rude', 'offTopic', 'other'] as const
type Reason = (typeof REASONS)[number]
const MAX_DETAILS = 500

// Asks what is wrong with a post, and sends it to the moderators. A report can't
// be taken back. Render it only while it is open, so it starts empty.
export function FlagModal({
  post,
  onFlagged,
  onClose,
}: {
  post: ForumPost
  onFlagged: (post: ForumPost) => void
  onClose: () => void
}) {
  const { t } = useAppTranslation('components/forum/post/FlagModal.tsx')
  const [reason, setReason] = useState<Reason | ''>('')
  const [details, setDetails] = useState('')
  const { busy, run } = useForumWrite()
  const [problem, setProblem] = useState<string | null>(null)
  // Whether they've tried to send it before it was complete. From then on, the
  // form says what it's missing.
  const [triedEarly, setTriedEarly] = useState(false)
  // "Something else" says nothing by itself.
  const needsDetails = reason === 'other'
  const missingReason = reason === ''
  const missingDetails = needsDetails && details.trim() === ''
  const isComplete = !missingReason && !missingDetails

  const send = async (event: FormEvent) => {
    event.preventDefault()
    if (busy) {
      return
    }
    if (!isComplete) {
      setTriedEarly(true)
      return
    }
    setProblem(null)
    // The moderators read reports in English, whatever the reporter's locale.
    const reasonText = i18n.t(`reasons.${reason}`, {
      ns: 'components/forum/post/FlagModal.tsx',
      lng: 'en',
    })
    await run(
      async () => {
        const reported = await reportPost(
          post.id,
          [reasonText, details.trim()].filter(Boolean).join(': ')
        )
        onFlagged(reported)
        onClose()
      },
      t('sendFailed'),
      setProblem
    )
  }

  return (
    <PostDialog
      open
      post={post}
      icon={<FlagIcon />}
      tone="amber"
      showPost={false}
      title={t('title')}
      description={t('description')}
      onClose={onClose}
      button={
        <button
          type="submit"
          form="flag-form"
          // It looks faded until the form is complete, but a click still
          // works, to say what's missing.
          className={`btn-primary btn-s ${isComplete ? '' : styles.incomplete}`}
          aria-disabled={!isComplete}
          disabled={busy}
        >
          {busy ? t('sending') : t('flagPost')}
        </button>
      }
    >
      <form id="flag-form" className={styles.form} onSubmit={send}>
        <fieldset>
          <legend>{t('whatsWrong')}</legend>
          {REASONS.map((choice) => (
            <label key={choice} className={styles.reason}>
              <input
                type="radio"
                name="flag-reason"
                checked={reason === choice}
                onChange={() => setReason(choice)}
              />
              {t(`reasons.${choice}`)}
            </label>
          ))}
        </fieldset>
        <label htmlFor="flag-details" className={styles.label}>
          {needsDetails ? t('moreInfo') : t('moreInfoOptional')}
        </label>
        <textarea
          id="flag-details"
          className={styles.details}
          rows={3}
          maxLength={MAX_DETAILS}
          placeholder={t('detailsPlaceholder')}
          value={details}
          onChange={(event) => setDetails(event.target.value)}
          aria-invalid={triedEarly && missingDetails}
        />
        {/* What's missing, under the box, as the forum's other errors show. */}
        {triedEarly && !isComplete && (
          <p role="alert" className={styles.problem}>
            {missingReason ? t('chooseReason') : t('describeIt')}
          </p>
        )}
        {problem && (
          <p role="alert" className={styles.problem}>
            {problem}
          </p>
        )}
      </form>
    </PostDialog>
  )
}
