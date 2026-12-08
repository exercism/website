import React, { useCallback, useEffect, useState } from 'react'
import { LoadingSpinner } from '@/components/forum/common/LoadingSpinner'
import { RelativeTime } from '@/components/forum/common/RelativeTime'
import { Modal } from '@/components/modals/Modal'
import type { ForumPost } from '@/components/forum/types'
import { fetchPostRevisions } from '@/utils/forum/api'
import { reportError } from '@/utils/forum/report-error'
import type { PostEdit } from '@/utils/forum/revision-diff'
import { buildPostEdits } from '@/utils/forum/revision-diff'
import { userOrDeleted } from '@/utils/forum/users'
import { RevisionDiff } from './RevisionDiff'
import styles from './PostRevisionsModal.module.css'

interface PostRevisionsModalProps {
  post: ForumPost
  onClose: () => void
}

// A post's edits, one at a time, each as the version before it beside the
// version after it. It opens on the latest edit.
export function PostRevisionsModal({ post, onClose }: PostRevisionsModalProps) {
  const {
    id: postId,
    number: postNumber,
    contentMarkdown: currentMarkdown,
  } = post
  const [edits, setEdits] = useState<PostEdit[] | null>(null)
  const [selected, setSelected] = useState(0)
  const [failed, setFailed] = useState(false)

  const load = useCallback(() => {
    setFailed(false)
    fetchPostRevisions(postId)
      .then((revisions) => {
        const loaded = buildPostEdits(revisions, currentMarkdown)
        setEdits(loaded)
        setSelected(loaded.length - 1)
      })
      .catch((error: unknown) => {
        reportError(error)
        setFailed(true)
      })
  }, [postId, currentMarkdown])
  useEffect(load, [load])

  return (
    <Modal
      open
      onClose={onClose}
      closeButton
      contentLabel={`Edit history of post #${postNumber}`}
      ReactModalClassName={styles.modal}
    >
      <div className={styles.container}>
        <h2 className={styles.title}>Edit history of post #{postNumber}</h2>
        {failed && (
          <p role="alert" className={styles.failed}>
            We couldn&apos;t load the edit history.{' '}
            <button type="button" onClick={load}>
              Try again
            </button>
          </p>
        )}
        {edits === null && !failed && (
          <LoadingSpinner label="Loading versions" />
        )}
        {edits?.length === 0 && (
          <p className={styles.empty}>There are no earlier versions to show.</p>
        )}
        {edits && edits.length > 0 && (
          <EditView edits={edits} selected={selected} onSelect={setSelected} />
        )}
      </div>
    </Modal>
  )
}

function EditView({
  edits,
  selected,
  onSelect,
}: {
  edits: PostEdit[]
  selected: number
  onSelect: (index: number) => void
}) {
  const edit = edits[selected]
  const isLatest = selected === edits.length - 1
  return (
    <>
      <div className={styles.header}>
        <p className={styles.byline}>
          Edited by <strong>{userOrDeleted(edit.editor).handle}</strong>{' '}
          <RelativeTime iso={edit.editedAt} />
        </p>
        {edits.length > 1 && (
          <nav className={styles.stepper} aria-label="Edits">
            <button
              type="button"
              className="btn-enhanced btn-xs"
              disabled={selected === 0}
              onClick={() => onSelect(selected - 1)}
            >
              ← Older
            </button>
            <span className={styles.position}>
              Edit {selected + 1} of {edits.length}
            </span>
            <button
              type="button"
              className="btn-enhanced btn-xs"
              disabled={isLatest}
              onClick={() => onSelect(selected + 1)}
            >
              Newer →
            </button>
          </nav>
        )}
      </div>
      <RevisionDiff
        before={edit.before}
        after={edit.after}
        beforeLabel={`Version ${edit.number}`}
        afterLabel={
          isLatest
            ? `Version ${edit.number + 1} (current)`
            : `Version ${edit.number + 1}`
        }
      />
    </>
  )
}
