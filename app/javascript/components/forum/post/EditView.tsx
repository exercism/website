import React from 'react'
import { Trans } from 'react-i18next'
import { RelativeTime } from '@/components/forum/common/RelativeTime'
import type { PostEdit } from '@/utils/forum/revision-diff'
import { userOrDeleted } from '@/utils/forum/users'
import { pageLocale } from '@/utils/page-locale'
import { useAppTranslation } from '@/i18n/useAppTranslation'
import { RevisionDiff } from './RevisionDiff'
import styles from './EditView.module.css'

// One edit in PostRevisionsModal: what the colours mean, buttons to step to
// the other edits, and the two versions.
export function EditView({
  edits,
  selected,
  onSelect,
  explainer,
}: {
  edits: PostEdit[]
  selected: number
  onSelect: (index: number) => void
  explainer: string
}) {
  const { t } = useAppTranslation('components/forum/post/EditView.tsx')
  const edit = edits[selected]
  const isLatest = selected === edits.length - 1
  return (
    <>
      <div className={styles.header}>
        {/* What the colours mean. Who made the edit, and when, is under the
            dialog's title (EditByline). */}
        <p className={styles.explainer}>{explainer}</p>
        {edits.length > 1 && (
          <nav className={styles.stepper} aria-label={t('edits')}>
            <button
              type="button"
              className="btn-default btn-xs"
              disabled={selected === 0}
              onClick={() => onSelect(selected - 1)}
            >
              {t('older')}
            </button>
            <span className={styles.position}>
              {t('position', {
                number: (selected + 1).toLocaleString(pageLocale()),
                total: edits.length.toLocaleString(pageLocale()),
              })}
            </span>
            <button
              type="button"
              className="btn-default btn-xs"
              disabled={isLatest}
              onClick={() => onSelect(selected + 1)}
            >
              {t('newer')}
            </button>
          </nav>
        )}
      </div>
      <RevisionDiff
        before={edit.before}
        after={edit.after}
        beforeLabel={t('version', { number: edit.number })}
        afterLabel={
          isLatest
            ? t('currentVersion', { number: edit.number + 1 })
            : t('version', { number: edit.number + 1 })
        }
      />
    </>
  )
}

// Who made an edit and when, under PostRevisionsModal's title.
export function EditByline({ edit }: { edit: PostEdit }) {
  useAppTranslation('components/forum/post/EditView.tsx')
  return (
    <p className={styles.byline}>
      <Trans
        i18nKey="editedBy"
        ns="components/forum/post/EditView.tsx"
        values={{ handle: userOrDeleted(edit.editor).handle }}
        components={{
          strong: <strong />,
          when: <RelativeTime iso={edit.editedAt} />,
        }}
      />
    </p>
  )
}
