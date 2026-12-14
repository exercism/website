import { useEffect, useState } from 'react'
import { router, usePage } from '@inertiajs/react'
import type {
  ForumThreadSummary,
  ThreadsIndexProps,
  ThreadStates,
} from '@/components/forum/types'

export interface HeldThreads {
  url: string
  // The list as the server last sent it.
  latest: ForumThreadSummary[]
  latestStates: ThreadStates
  // The list as it was when the reader last saw its order change.
  applied: ForumThreadSummary[]
  // The rows on screen: the applied order, with each thread's latest details.
  threads: ForumThreadSummary[]
  states: ThreadStates
}

// These are pure, so the tests call them directly.

export function applyLatest(
  url: string,
  latest: ForumThreadSummary[],
  latestStates: ThreadStates
): HeldThreads {
  return {
    url,
    latest,
    latestStates,
    applied: latest,
    threads: latest,
    states: latestStates,
  }
}

// A row whose thread has left the list keeps the details it had.
export function holdLatest(
  held: HeldThreads,
  latest: ForumThreadSummary[],
  latestStates: ThreadStates
): HeldThreads {
  // With no rows on screen, there is nothing to move.
  if (held.applied.length === 0 || isSameOrder(held.applied, latest)) {
    return applyLatest(held.url, latest, latestStates)
  }
  return {
    ...held,
    latest,
    latestStates,
    threads: held.threads.map(
      (thread) => latest.find(({ id }) => id === thread.id) ?? thread
    ),
    states: { ...held.states, ...latestStates },
  }
}

export function hasChanged({ applied, latest }: HeldThreads): boolean {
  return !isSameOrder(applied, latest)
}

// The threads that are new to the list or have a newer last post. A thread that
// only moved up from the next page, because another one was deleted, is neither.
export function changedIds({ applied, latest }: HeldThreads): number[] {
  const newest = applied
    .map(({ lastPostedAt }) => lastPostedAt)
    .reduce((a, b) => (a > b ? a : b), '')
  return latest
    .filter(({ id, lastPostedAt }) => {
      const before = applied.find((thread) => thread.id === id)
      return before
        ? before.lastPostedAt !== lastPostedAt
        : lastPostedAt > newest
    })
    .map(({ id }) => id)
}

export function countChanged(held: HeldThreads): number {
  return changedIds(held).length
}

function isSameOrder(
  a: ForumThreadSummary[],
  b: ForumThreadSummary[]
): boolean {
  return a.length === b.length && a.every(({ id }, i) => id === b[i].id)
}

/**
 * The thread list's rows, which never move under the reader. When a live
 * refresh brings the same threads in the same order, the rows show their new
 * details. When it brings other threads or another order, the rows stay where
 * they are until the reader calls apply. A list that the reader asked for, such
 * as another page or the same tab again, shows at once.
 */
export function useHeldThreads(
  latest: ForumThreadSummary[],
  latestStates: ThreadStates
): {
  threads: ForumThreadSummary[]
  states: ThreadStates
  hasChanged: boolean
  changedCount: number
  // The threads that Show will bring in or move, so their rows can be marked.
  changedIds: number[]
  apply: () => void
} {
  const { url } = usePage()
  const [saved, setSaved] = useState(() =>
    applyLatest(url, latest, latestStates)
  )

  let held = saved
  if (held.url !== url) {
    held = applyLatest(url, latest, latestStates)
  } else if (held.latest !== latest || held.latestStates !== latestStates) {
    held = holdLatest(held, latest, latestStates)
  }
  if (held !== saved) {
    setSaved(held)
  }

  // A visit to the list that is already showing doesn't change the URL. Live
  // refreshes are async, and the reader's own visits aren't.
  useEffect(() => {
    let visitId: string | null = null
    const stopStart = router.on('start', ({ detail: { visit } }) => {
      if (!visit.async) {
        visitId = visit.id
      }
    })
    const stopSuccess = router.on('success', ({ detail }) => {
      const props = detail.page.props as unknown as Partial<ThreadsIndexProps>
      if (detail.visitId === visitId && props.threads && props.threadStates) {
        setSaved(
          applyLatest(
            detail.page.url,
            props.threads.results,
            props.threadStates
          )
        )
      }
    })
    return () => {
      stopStart()
      stopSuccess()
    }
  }, [])

  return {
    threads: held.threads,
    states: held.states,
    hasChanged: hasChanged(held),
    changedCount: countChanged(held),
    changedIds: changedIds(held),
    apply: () =>
      setSaved(({ url, latest, latestStates }) =>
        applyLatest(url, latest, latestStates)
      ),
  }
}
