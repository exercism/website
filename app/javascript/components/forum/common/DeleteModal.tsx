import React from 'react'
import { Modal } from '@/components/modals/Modal'
import { TrashIcon } from '../icons'
import theme from '../layout/ForumTheme.module.css'
import styles from './DeleteModal.module.css'

interface DeleteModalProps {
  open: boolean
  title: string
  description: string
  deleteLabel: string
  onDelete: () => void
  onClose: () => void
}

// Asks before something is deleted. Cancel has the focus when it opens, so a
// stray Enter deletes nothing.
export function DeleteModal({
  open,
  title,
  description,
  deleteLabel,
  onDelete,
  onClose,
}: DeleteModalProps) {
  return (
    <Modal
      open={open}
      onClose={onClose}
      className={styles.overlay}
      ReactModalClassName={`${styles.modal} ${theme.theme}`}
      aria={{ labelledby: 'delete-title', describedby: 'delete-description' }}
    >
      <span className={styles.icon}>
        <TrashIcon />
      </span>
      <div className={styles.text}>
        <h3 id="delete-title" className={styles.title}>
          {title}
        </h3>
        <p id="delete-description" className={styles.description}>
          {description}
        </p>
      </div>
      <div className={styles.buttons}>
        <button
          type="button"
          className="btn-default btn-s"
          autoFocus
          onClick={onClose}
        >
          Cancel
        </button>
        <button
          type="button"
          className={`btn-s ${styles.delete}`}
          onClick={onDelete}
        >
          {deleteLabel}
        </button>
      </div>
    </Modal>
  )
}
