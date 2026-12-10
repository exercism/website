import { useSyncExternalStore } from 'react'
import type { ForumPost, ForumThread } from '@/components/forum/types'

// The replies the viewer deleted on this page, until they leave it or reload,
// so each can say so with Undo. It keeps the reply as it was before, which Undo
// puts back, and the thread that came back from deleting it.
export interface RecentlyDeleted {
  before: ForumPost
  thread: ForumThread
}

let deleted = new Map<number, RecentlyDeleted>()
const listeners = new Set<() => void>()

function change(next: Map<number, RecentlyDeleted>) {
  deleted = next
  listeners.forEach((listener) => listener())
}

export function markRecentlyDeleted(entry: RecentlyDeleted): void {
  change(new Map(deleted).set(entry.before.id, entry))
}

export function forgetRecentlyDeleted(postId: number): void {
  const next = new Map(deleted)
  next.delete(postId)
  change(next)
}

function subscribe(listener: () => void) {
  listeners.add(listener)
  return () => {
    listeners.delete(listener)
  }
}

// The entry for a reply the viewer just deleted, or undefined.
export function useRecentlyDeleted(
  postId: number
): RecentlyDeleted | undefined {
  return useSyncExternalStore(
    subscribe,
    () => deleted.get(postId),
    () => undefined
  )
}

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
