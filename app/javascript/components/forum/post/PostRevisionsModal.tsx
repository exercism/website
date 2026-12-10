import React, { useCallback, useEffect, useState } from 'react'
import { LoadingSpinner } from '@/components/forum/common/LoadingSpinner'
import { Modal } from '@/components/modals/Modal'
import type { ForumPost } from '@/components/forum/types'
import { fetchPostRevisions } from '@/utils/forum/api'
import { reportError } from '@/utils/forum/report-error'
import { buildPostEdits, type PostEdit } from '@/utils/forum/revision-diff'
import { useAppTranslation } from '@/i18n/useAppTranslation'
import { EditByline, EditView } from './EditView'
import theme from '../layout/ForumTheme.module.css'
import dialog from '../common/PostDialog.module.css'
import { CloseIcon, PencilIcon } from '../icons'
import styles from './PostRevisionsModal.module.css'

interface PostRevisionsModalProps {
  post: ForumPost
  onClose: () => void
}

// A post's edits, one at a time, each as the version before it beside the
// version after it. It opens on the latest edit.
export function PostRevisionsModal({ post, onClose }: PostRevisionsModalProps) {
  const { t } = useAppTranslation(
    'components/forum/post/PostRevisionsModal.tsx'
  )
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
      contentLabel={t('title', { number: postNumber })}
      className={dialog.overlay}
      ReactModalClassName={`${dialog.modal} ${theme.theme} ${styles.modal}`}
    >
      <div className={styles.container}>
        {/* In the style of the forum's other dialogs (common/PostDialog.tsx),
            with a pencil. */}
        <header className={dialog.header}>
          <span className={`${dialog.icon} ${dialog.purple}`}>
            <PencilIcon />
          </span>
          <div className={`${dialog.titles} ${styles.title}`}>
            <h2 className={dialog.title}>
              {t('title', { number: postNumber })}
            </h2>
            {edits && edits.length > 0 && <EditByline edit={edits[selected]} />}
          </div>
          <button
            type="button"
            className={styles.close}
            aria-label={t('close')}
            onClick={onClose}
          >
            <CloseIcon />
          </button>
        </header>
        {failed && (
          <p role="alert" className={styles.failed}>
            {t('loadFailed')}{' '}
            <button type="button" onClick={load}>
              {t('tryAgain')}
            </button>
          </p>
        )}
        {edits === null && !failed && <LoadingSpinner label={t('loading')} />}
        {edits?.length === 0 && <p className={styles.empty}>{t('empty')}</p>}
        {edits && edits.length > 0 && (
          <EditView
            edits={edits}
            selected={selected}
            onSelect={setSelected}
            explainer={t('explainer')}
          />
        )}
      </div>
    </Modal>
  )
}
