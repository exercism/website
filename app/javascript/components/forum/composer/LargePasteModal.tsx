import React from 'react'
import { Modal } from '@/components/modals/Modal'
import { useAppTranslation } from '@/i18n/useAppTranslation'
import { formatCount } from '@/utils/forum/format'
import { CodeBlockIcon } from '../icons'
// The forum's dialog style (common/PostDialog.tsx).
import dialog from '../common/PostDialog.module.css'
import theme from '../layout/ForumTheme.module.css'
import styles from './LargePasteModal.module.css'

export type PasteChoice = 'asIs' | 'codeBlock' | 'spoiler'

interface LargePasteModalProps {
  open: boolean
  lines: number
  onChoose: (choice: PasteChoice) => void
  // Closing it pastes nothing.
  onClose: () => void
}

// Asks how to paste a large block of text. Code pasted as plain text loses its
// spacing in the post, so the composer offers a code block, or a code block in
// a spoiler for code that gives an answer away. "Code block" has the focus, so
// Enter picks it.
export function LargePasteModal({
  open,
  lines,
  onChoose,
  onClose,
}: LargePasteModalProps) {
  const { t } = useAppTranslation(
    'components/forum/composer/LargePasteModal.tsx'
  )
  return (
    <Modal
      open={open}
      onClose={onClose}
      className={dialog.overlay}
      ReactModalClassName={`${dialog.modal} ${styles.modal} ${theme.theme}`}
      aria={{
        labelledby: 'large-paste-title',
        describedby: 'large-paste-description',
      }}
    >
      <header className={dialog.header}>
        <span className={`${dialog.icon} ${dialog.purple}`}>
          <CodeBlockIcon />
        </span>
        <div className={dialog.titles}>
          <h3 id="large-paste-title" className={dialog.title}>
            {t('title')}
          </h3>
        </div>
      </header>
      <p id="large-paste-description" className={dialog.description}>
        {t('description', {
          count: lines,
          formattedCount: formatCount(lines),
        })}
      </p>
      <div className={`${dialog.buttons} ${styles.buttons}`}>
        <button
          type="button"
          className="btn-default btn-s"
          onClick={() => onChoose('asIs')}
        >
          {t('asIs')}
        </button>
        <button
          type="button"
          className="btn-default btn-s"
          onClick={() => onChoose('spoiler')}
        >
          {t('spoiler')}
        </button>
        <button
          type="button"
          className="btn-primary btn-s"
          autoFocus
          onClick={() => onChoose('codeBlock')}
        >
          {t('codeBlock')}
        </button>
      </div>
    </Modal>
  )
}
