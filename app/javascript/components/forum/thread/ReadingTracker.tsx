import { useEffect, useRef } from 'react'
import type { ForumPost } from '@/components/forum/types'
import { PAGE_GONE_EVENT } from '@/inertia/page-load-fallback'
import { useViewer } from '@/hooks/forum/use-viewer'
import { updateReading } from '@/utils/forum/api'
import { reportError } from '@/utils/forum/report-error'

const SAVE_DELAY_MS = 2000

/**
 * Records the furthest post the signed-in user has scrolled to, so thread lists
 * can show what is unread. It watches the posts on the page and saves at most
 * once every two seconds. Once the thread has gone, there is nothing to save.
 */
export function ReadingTracker({
  threadId,
  posts,
}: {
  threadId: number
  posts: ForumPost[]
}) {
  const isSignedIn = useViewer() !== null
  const postIds = posts.map((post) => post.id).join(',')
  const furthestSeen = useRef(0)
  const lastSaved = useRef(0)

  useEffect(() => {
    if (!isSignedIn) {
      return
    }
    let timer: ReturnType<typeof setTimeout> | null = null

    const save = () => {
      timer = null
      if (furthestSeen.current > lastSaved.current) {
        lastSaved.current = furthestSeen.current
        updateReading(threadId, furthestSeen.current).catch(reportSaveError)
      }
    }

    const seen = (entries: IntersectionObserverEntry[]) => {
      entries.forEach((entry) => {
        if (!entry.isIntersecting) {
          return
        }
        const number = Number((entry.target as HTMLElement).dataset.postNumber)
        if (number > furthestSeen.current) {
          furthestSeen.current = number
          timer ??= setTimeout(save, SAVE_DELAY_MS)
        }
      })
    }
    // A post is read once half of it is on screen. A post taller than twice
    // the window is never half on screen, so it is also read once it reaches
    // the middle of the window. A short post can't always reach the middle,
    // for example at the end of the page, so both are needed.
    const observers = [
      new IntersectionObserver(seen, { threshold: 0.5 }),
      new IntersectionObserver(seen, { rootMargin: '-50% 0px -50% 0px' }),
    ]

    document
      .querySelectorAll<HTMLElement>('[data-post-number]')
      .forEach((element) =>
        observers.forEach((observer) => observer.observe(element))
      )

    const stop = () => {
      observers.forEach((observer) => observer.disconnect())
      if (timer) {
        clearTimeout(timer)
        timer = null
      }
    }
    document.addEventListener(PAGE_GONE_EVENT, stop)

    return () => {
      document.removeEventListener(PAGE_GONE_EVENT, stop)
      observers.forEach((observer) => observer.disconnect())
      if (timer) {
        clearTimeout(timer)
        save()
      }
    }
  }, [isSignedIn, threadId, postIds])

  return null
}

// The thread can be deleted just before a save, and before the page hears of it.
function reportSaveError(error: unknown): void {
  if (error instanceof Response && error.status === 404) {
    return
  }
  reportError(error)
}
