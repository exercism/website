import React, { useState, type FormEvent } from 'react'
import type { ForumPost } from '@/components/forum/types'
import { ForumRequestError, reportPost } from '@/utils/forum/api'
import { reportError } from '@/utils/forum/report-error'
import { PostDialog } from '../common/PostDialog'
import { FlagIcon } from '../icons'
import styles from './FlagModal.module.css'

const OTHER = 'Something else'
const REASONS = [
  'Spam or advertising',
  'Rude or disrespectful',
  'Off-topic or in the wrong place',
  OTHER,
]
const MAX_DETAILS = 500

// Asks what is wrong with a post, and sends it to the moderators. A report can't
// be taken back. Render it only while it is open, so it starts empty.
export function FlagModal({
  post,
  onFlagged,
  onClose,
}: {
  post: ForumPost
  onFlagged: () => void
  onClose: () => void
}) {
  const [reason, setReason] = useState('')
  const [details, setDetails] = useState('')
  const [busy, setBusy] = useState(false)
  const [problem, setProblem] = useState<string | null>(null)
  // "Something else" says nothing by itself.
  const needsDetails = reason === OTHER
  const isComplete = reason !== '' && (!needsDetails || details.trim() !== '')

  const send = async (event: FormEvent) => {
    event.preventDefault()
    if (busy || !isComplete) {
      return
    }
    setBusy(true)
    setProblem(null)
    try {
      await reportPost(
        post.id,
        [reason, details.trim()].filter(Boolean).join(': ')
      )
      onFlagged()
      onClose()
    } catch (error) {
      setBusy(false)
      if (error instanceof ForumRequestError) {
        setProblem(error.message)
      } else {
        reportError(error)
        setProblem("We couldn't send your flag. Please try again.")
      }
    }
  }

  return (
    <PostDialog
      open
      post={post}
      icon={<FlagIcon />}
      tone="amber"
      title="Flag this post?"
      description="It will be hidden while a moderator checks it. You can't undo this."
      onClose={onClose}
      button={
        <button
          type="submit"
          form="flag-form"
          className="btn-primary btn-s"
          disabled={busy || !isComplete}
        >
          {busy ? 'Sending\u2026' : 'Flag post'}
        </button>
      }
    >
      <form id="flag-form" className={styles.form} onSubmit={send}>
        <fieldset>
          <legend>What&apos;s wrong with it?</legend>
          {REASONS.map((choice) => (
            <label key={choice} className={styles.reason}>
              <input
                type="radio"
                name="flag-reason"
                checked={reason === choice}
                onChange={() => setReason(choice)}
              />
              {choice}
            </label>
          ))}
        </fieldset>
        <label htmlFor="flag-details" className={styles.label}>
          More info{needsDetails ? '' : ' (optional)'}
        </label>
        <textarea
          id="flag-details"
          className={styles.details}
          rows={3}
          maxLength={MAX_DETAILS}
          placeholder="Anything that would help a moderator"
          value={details}
          onChange={(event) => setDetails(event.target.value)}
        />
        {problem && (
          <p role="alert" className={styles.problem}>
            {problem}
          </p>
        )}
      </form>
    </PostDialog>
  )
}
