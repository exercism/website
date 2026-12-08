import React from 'react'
import { RelativeTime } from '@/components/forum/common/RelativeTime'
import type { PostEdit } from '@/utils/forum/revision-diff'
import { userOrDeleted } from '@/utils/forum/users'
import { RevisionDiff } from './RevisionDiff'
import styles from './EditView.module.css'

// One edit in PostRevisionsModal: who made it and when, buttons to step to the
// other edits, and the two versions.
export function EditView({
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
