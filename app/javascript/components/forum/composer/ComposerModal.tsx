import React, { type ReactNode } from 'react'
import { Modal } from '@/components/modals/Modal'
import styles from './ComposerModal.module.css'

interface ComposerModalProps {
  label: string
  open: boolean
  onClose: () => void
  // Whether Escape closes it.
  dismissible?: boolean
  children: ReactNode
}

// A composer that fills the screen.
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
      cover
      contentLabel={label}
      shouldCloseOnOverlayClick={false}
      shouldCloseOnEsc={dismissible}
      ReactModalClassName={styles.content}
    >
      {children}
    </Modal>
  )
}
