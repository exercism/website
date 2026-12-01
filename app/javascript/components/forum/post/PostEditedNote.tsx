import React, { useState } from 'react'
import type { ForumPost } from '@/components/forum/types'
import { useViewer } from '@/hooks/forum/use-viewer'
import { goToSignIn } from '@/utils/forum/sign-in'
import { PostRevisionsModal } from './PostRevisionsModal'
import styles from './PostEditedNote.module.css'

// "Edited", for a post with earlier versions. Opens the list of versions. The
// revisions endpoint needs a session, so a signed-out visitor signs in first.
export function PostEditedNote({ post }: { post: ForumPost }) {
  const viewer = useViewer()
  const [open, setOpen] = useState(false)

  if (!post.edited_at || post.revisions_count === 0) {
    return <span />
  }
  return (
    <>
      <button
        type="button"
        className={styles.note}
        onClick={() => (viewer ? setOpen(true) : goToSignIn())}
      >
        Edited · {post.revisions_count} earlier{' '}
        {post.revisions_count === 1 ? 'version' : 'versions'}
      </button>
      {open && (
        <PostRevisionsModal post={post} onClose={() => setOpen(false)} />
      )}
    </>
  )
}
