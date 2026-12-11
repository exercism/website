import { useState } from 'react'
import toast from 'react-hot-toast'
import { ForumRequestError, refusalMessage } from '@/utils/forum/errors'
import { reportError } from '@/utils/forum/report-error'

type Run = (
  write: () => Promise<void>,
  fallback: string,
  showProblem?: (message: string) => void
) => Promise<void>

/**
 * Runs one forum write at a time, and ignores a call while one is running. If
 * the write fails, the user sees the server's reason, or the fallback when
 * there is none, in a toast or with showProblem. A refusal with a reason, such
 * as the rate limit, is normal, so only failures without one go to Sentry.
 */
export function useForumWrite(): { busy: boolean; run: Run } {
  const [busy, setBusy] = useState(false)

  const run: Run = async (write, fallback, showProblem = toast.error) => {
    if (busy) {
      return
    }
    setBusy(true)
    try {
      await write()
    } catch (error) {
      if (!(error instanceof ForumRequestError)) {
        reportError(error)
      }
      showProblem(refusalMessage(error, fallback))
    } finally {
      setBusy(false)
    }
  }

  return { busy, run }
}
