import { useState } from 'react'
import toast from 'react-hot-toast'
import type { ForumPost, ForumThread } from '@/components/forum/types'
import { useThreadPageUpdates } from '@/hooks/forum/thread-page-updates'
import {
  ForumRequestError,
  markResolution,
  unmarkResolution,
} from '@/utils/forum/api'
import { reportError } from '@/utils/forum/report-error'

// Marks a post as the thread's answer, or unmarks it if it already is. The post
// says it worked (Post.tsx).
export function useAnswerToggle(
  post: ForumPost,
  thread: ForumThread
): { busy: boolean; toggle: () => Promise<void> } {
  const threadPage = useThreadPageUpdates()
  const [busy, setBusy] = useState(false)

  const toggle = async () => {
    setBusy(true)
    try {
      threadPage.resolutionChanged(
        post.isResolution
          ? await unmarkResolution(thread.id)
          : await markResolution(thread.id, post.id)
      )
    } catch (error) {
      if (error instanceof ForumRequestError) {
        toast.error(error.message)
      } else {
        reportError(error)
        toast.error("We couldn't update the answer. Please try again.")
      }
    } finally {
      setBusy(false)
    }
  }

  return { busy, toggle }
}
