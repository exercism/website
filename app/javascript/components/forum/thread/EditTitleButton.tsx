import React, { useId, useRef, useState } from 'react'
import toast from 'react-hot-toast'
import type { ForumThread } from '@/components/forum/types'
import { useForumWrite } from '@/hooks/forum/use-forum-write'
import { useThreadPageUpdates } from '@/hooks/forum/thread-page-updates'
import { updateThreadTitle } from '@/utils/forum/api'
import { useAppTranslation } from '@/i18n/useAppTranslation'
import { ActionTip } from '../common/ActionTip'
import { PostDialog } from '../common/PostDialog'
import { PencilIcon } from '../icons'
import watchStyles from '../common/WatchButton.module.css'
import styles from './EditTitleButton.module.css'

const MIN_LENGTH = 5
const MAX_LENGTH = 255

// The pencil after the thread's title, for its author and moderators. It
// opens a dialog to change the title.
export function EditTitleButton({ thread }: { thread: ForumThread }) {
  const { t } = useAppTranslation('components/forum/thread/EditTitleButton.tsx')
  const [editing, setEditing] = useState(false)
  const [title, setTitle] = useState(thread.title)
  const input = useRef<HTMLInputElement>(null)
  const { busy, run } = useForumWrite()
  const threadPage = useThreadPageUpdates()
  const trimmed = title.trim()
  const isTooShort = trimmed.length < MIN_LENGTH
  const canSave = !isTooShort && !busy
  const errorId = useId()

  const open = () => {
    setTitle(thread.title)
    setEditing(true)
  }

  const save = () => {
    if (!canSave) return
    if (trimmed === thread.title) return setEditing(false)

    run(async () => {
      const { thread: changed } = await updateThreadTitle(thread.id, trimmed)
      threadPage.threadChanged(changed)
      setEditing(false)
      toast.success(t('saved'))
    }, t('saveFailed'))
  }

  return (
    <span className={styles.edit}>
      <ActionTip label={t('editTitle')}>
        <button
          type="button"
          aria-label={t('editTitle')}
          className={watchStyles.button}
          onClick={open}
        >
          <PencilIcon />
        </button>
      </ActionTip>
      <PostDialog
        open={editing}
        icon={<PencilIcon />}
        tone="purple"
        title={t('title')}
        description={t('description')}
        showPost={false}
        onAfterOpen={() => {
          input.current?.focus()
          input.current?.select()
        }}
        onClose={() => setEditing(false)}
        button={
          <button
            type="button"
            className="btn-primary btn-s"
            onClick={save}
            disabled={!canSave}
          >
            {t('save')}
          </button>
        }
      >
        <input
          ref={input}
          className={styles.input}
          aria-label={t('titleLabel')}
          value={title}
          maxLength={MAX_LENGTH}
          aria-invalid={isTooShort}
          aria-describedby={isTooShort ? errorId : undefined}
          onChange={(e) => setTitle(e.target.value)}
          onKeyDown={(e) => {
            if (e.key === 'Enter') {
              e.preventDefault()
              save()
            }
          }}
        />
        {isTooShort ? (
          <p id={errorId} role="alert" className={styles.error}>
            {t('tooShort', { count: MIN_LENGTH })}
          </p>
        ) : null}
      </PostDialog>
    </span>
  )
}
