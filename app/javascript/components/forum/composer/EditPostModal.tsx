import React from 'react'
import type { ForumPost, ForumThreadRef } from '@/components/forum/types'
import { Composer } from './Composer'
import { ComposerModal } from './ComposerModal'

interface EditPostModalProps {
  post: ForumPost
  thread: ForumThreadRef
  open: boolean
  onClose: () => void
}

export function EditPostModal({
  post,
  thread,
  open,
  onClose,
}: EditPostModalProps) {
  return (
    <ComposerModal
      label={`Edit post #${post.number}`}
      open={open}
      onClose={onClose}
      dismissible={false}
    >
      <Composer
        target={{
          kind: 'edit',
          thread,
          post: { id: post.id, number: post.number },
          initialMarkdown: post.content_markdown,
        }}
        onClose={onClose}
        onPublished={onClose}
      />
    </ComposerModal>
  )
}
