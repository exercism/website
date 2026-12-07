import React, { type ReactNode } from 'react'
import { Modal } from '@/components/modals/Modal'
import theme from '../layout/ForumTheme.module.css'
import styles from './ComposerModal.module.css'

interface ComposerModalProps {
  label: string
  open: boolean
  onClose: () => void
  // Whether Escape closes it.
  dismissible?: boolean
  children: ReactNode
}

// A composer over the page. A click outside doesn't close it, so a stray click
// can't interrupt the writing.
export function ComposerModal({
  label,
  open,
  onClose,
  dismissible = true,
  children,
}: ComposerModalProps) {
  return (
    <Modal
      open={open}
      onClose={onClose}
      className={styles.overlay}
      contentLabel={label}
      shouldCloseOnOverlayClick={false}
      shouldCloseOnEsc={dismissible}
      ReactModalClassName={`${styles.content} ${theme.theme}`}
    >
      {children}
    </Modal>
  )
}
