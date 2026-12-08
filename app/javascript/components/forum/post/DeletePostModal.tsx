import React from 'react'
import type { ForumPost } from '@/components/forum/types'
import { PostDialog } from '../common/PostDialog'
import { TrashLinesIcon } from '../icons'
import styles from './DeletePostModal.module.css'

interface DeletePostModalProps {
  open: boolean
  post: ForumPost
  title: string
  description: string
  deleteLabel: string
  onDelete: () => void
  onClose: () => void
}

// Asks before a post is deleted, and shows which one.
export function DeletePostModal({
  deleteLabel,
  onDelete,
  ...dialog
}: DeletePostModalProps) {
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
