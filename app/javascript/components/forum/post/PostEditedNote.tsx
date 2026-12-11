import React, { useState } from 'react'
import { Trans } from 'react-i18next'
import { RelativeTime } from '@/components/forum/common/RelativeTime'
import type { ForumPost } from '@/components/forum/types'
import { useAppTranslation } from '@/i18n/useAppTranslation'
import { PostRevisionsModal } from './PostRevisionsModal'
import styles from './PostEditedNote.module.css'

// "Edited 3h ago", for a post with earlier versions. Hovering over the time
// shows the exact time. Clicking opens the list of versions, which anyone
// who can read the post can see.
export function PostEditedNote({ post }: { post: ForumPost }) {
  // Trans reads this namespace, and the hook loads it and the i18n setup.
  useAppTranslation('components/forum/post/PostEditedNote.tsx')
  const [open, setOpen] = useState(false)

  if (!post.editedAt || post.revisionsCount === 0) {
    return <span />
  }
  return (
    <>
      <button
        type="button"
        className={styles.note}
        onClick={() => setOpen(true)}
        aria-haspopup="dialog"
      >
        <Trans
          i18nKey="edited"
          ns="components/forum/post/PostEditedNote.tsx"
          components={{ when: <RelativeTime iso={post.editedAt} /> }}
        />
      </button>
      {open && (
        <PostRevisionsModal post={post} onClose={() => setOpen(false)} />
      )}
    </>
  )
}
