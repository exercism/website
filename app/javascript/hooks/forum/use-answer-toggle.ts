import type { ForumPost, ForumThread } from '@/components/forum/types'
import { useForumWrite } from '@/hooks/forum/use-forum-write'
import { useThreadPageUpdates } from '@/hooks/forum/thread-page-updates'
import { markResolution, unmarkResolution } from '@/utils/forum/api'

// Marks a post as the thread's answer, or unmarks it if it already is. The post
// says it worked (Post.tsx).
export function useAnswerToggle(
  post: ForumPost,
  thread: ForumThread
): { busy: boolean; toggle: () => Promise<void> } {
  const threadPage = useThreadPageUpdates()
  const { busy, run } = useForumWrite()

  const toggle = () =>
    run(async () => {
      threadPage.resolutionChanged(
        post.isResolution
          ? await unmarkResolution(thread.id)
          : await markResolution(thread.id, post.id)
      )
    }, "We couldn't update the answer. Please try again.")

  return { busy, toggle }
}
