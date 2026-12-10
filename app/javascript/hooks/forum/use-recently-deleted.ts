import { useSyncExternalStore } from 'react'

// The threads the viewer deleted on this page, until they leave it or reload,
// so the page can say so, with Undo.
let deletedThreads = new Set<number>()
const threadListeners = new Set<() => void>()

function changeThreads(next: Set<number>) {
  deletedThreads = next
  threadListeners.forEach((listener) => listener())
}

export function markThreadRecentlyDeleted(threadId: number): void {
  changeThreads(new Set(deletedThreads).add(threadId))
}

export function forgetThreadRecentlyDeleted(threadId: number): void {
  const next = new Set(deletedThreads)
  next.delete(threadId)
  changeThreads(next)
}

function subscribeThreads(listener: () => void) {
  threadListeners.add(listener)
  return () => {
    threadListeners.delete(listener)
  }
}

export function useThreadRecentlyDeleted(threadId: number): boolean {
  return useSyncExternalStore(
    subscribeThreads,
    () => deletedThreads.has(threadId),
    () => false
  )
}
