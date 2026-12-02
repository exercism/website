import React, { useState } from 'react'
import { RelativeTime } from '@/components/forum/common/RelativeTime'
import type { ForumPost } from '@/components/forum/types'
import { PostRevisionsModal } from './PostRevisionsModal'
import styles from './PostEditedNote.module.css'

// "Edited 3h ago", for a post with earlier versions. Hovering over the time
// shows the exact time. Clicking opens the list of versions, which anyone
// who can read the post can see.
export function PostEditedNote({ post }: { post: ForumPost }) {
  const [open, setOpen] = useState(false)

  if (!post.edited_at || post.revisions_count === 0) {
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
        Edited <RelativeTime iso={post.edited_at} />
      </button>
      {open && (
        <PostRevisionsModal post={post} onClose={() => setOpen(false)} />
      )}
    </>
  )
}
