import { useEffect, useRef, useState } from 'react'
import type { DraftKey, ForumDraft } from '@/components/forum/types'
import { deleteDraft, saveDraft, saveDraftOnLeave } from '@/utils/forum/api'
import { reportError } from '@/utils/forum/report-error'

const SAVE_DELAY_MS = 1000

export type DraftStatus = 'idle' | 'saving' | 'saved' | 'error'

/**
 * Saves the composer's content as a draft, so it survives a closed tab and can
 * be picked up on another device. Changes are saved a second after typing
 * stops, and any unsaved change is sent when the page is hidden or closed.
 *
 * With a null key (editing a post), nothing is saved.
 */
export function useDraft(key: DraftKey | null) {
  const [status, setStatus] = useState<DraftStatus>('idle')
  const pending = useRef<ForumDraft | null>(null)
  const timer = useRef<ReturnType<typeof setTimeout> | null>(null)
  const isStopped = useRef(false)

  const clearTimer = () => {
    if (timer.current) {
      clearTimeout(timer.current)
    }
  }

  useEffect(() => {
    if (!key) {
      return
    }
    // Takes the change that is waiting. While a post is publishing, it is
    // kept, in case the publish fails.
    const takePending = () => {
      if (isStopped.current) {
        return null
      }
      const toSave = pending.current
      pending.current = null
      return toSave
    }
    const flushOnHide = () => {
      const toSave = takePending()
      if (toSave) {
        saveDraftOnLeave(key, toSave).catch(() => undefined)
      }
    }
    window.addEventListener('pagehide', flushOnHide)
    // A keepalive request outlives the page, but browsers refuse one with a
    // body over 64KiB. A composer that closes leaves the page open, so it
    // sends a normal request, which takes a draft of any length.
    return () => {
      window.removeEventListener('pagehide', flushOnHide)
      clearTimer()
      const toSave = takePending()
      if (toSave) {
        saveDraft(key, toSave).catch(reportError)
      }
    }
  }, [key])

  const scheduleSave = () => {
    if (!key) {
      return
    }
    clearTimer()
    timer.current = setTimeout(() => {
      const toSave = pending.current
      pending.current = null
      if (!toSave) {
        return
      }
      setStatus('saving')
      saveDraft(key, toSave)
        .then(() => setStatus('saved'))
        .catch((error: unknown) => {
          reportError(error)
          // Keep the change, so the next save or the page-hide flush sends it.
          pending.current ??= toSave
          setStatus('error')
        })
    }, SAVE_DELAY_MS)
  }

  const update = (draft: ForumDraft) => {
    if (!key) {
      return
    }
    pending.current = draft
    if (!isStopped.current) {
      scheduleSave()
    }
  }

  // While the post is being published, a save could bring back the draft that
  // the server has just deleted.
  const hold = () => {
    isStopped.current = true
    clearTimer()
  }

  const release = () => {
    isStopped.current = false
    if (pending.current) {
      scheduleSave()
    }
  }

  // Publishing deletes the draft on the server. A save that was already on its
  // way may have put it back, so delete it again.
  const discard = () => {
    isStopped.current = true
    pending.current = null
    clearTimer()
    if (key) {
      deleteDraft(key).catch(reportError)
    }
  }

  return { status, update, hold, release, discard }
}
