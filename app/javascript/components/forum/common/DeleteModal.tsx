import React from 'react'
import type { ForumPost } from '@/components/forum/types'
import { TrashLinesIcon } from '../icons'
import { PostDialog } from './PostDialog'
import styles from './PostDialog.module.css'

interface DeleteModalProps {
  open: boolean
  post: ForumPost
  title: string
  description: string
  deleteLabel: string
  onDelete: () => void
  onClose: () => void
}

// Asks before a post is deleted, and shows which one.
export function DeleteModal({
  deleteLabel,
  onDelete,
  ...dialog
}: DeleteModalProps) {
  return (
    <PostDialog
      {...dialog}
      icon={<TrashLinesIcon />}
      tone="red"
      button={
        <button
          type="button"
          className={`btn-s ${styles.delete}`}
          onClick={onDelete}
        >
          {deleteLabel}
        </button>
      }
    />
  )
}
