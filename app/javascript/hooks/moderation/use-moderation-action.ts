import { useCallback, useState } from 'react'
import { fetchJSON } from '@/utils/fetch-json'
import { requestPropsReload } from '@/utils/moderation/reload-props'
import { useFlash } from '@/components/admin/Flash'

// The server tells every moderation page when something changes, and that
// includes the page that made the change. If that message doesn't arrive, the
// page reloads its props anyway after this long.
const RELOAD_FALLBACK = 1500

const ALREADY_HANDLED = 'moderation_already_handled'
const UNKNOWN_ERROR = 'That did not work. Please try again.'

type ActionOptions = {
  method?: 'POST' | 'DELETE'
  body?: Record<string, string>
  // Asks the moderator this question first, and does nothing if they cancel.
  confirm?: string
}

type APIError = { type: string | null; message: string }

// Sends a moderator's decision to the API, shows the message that comes back
// and brings the page up to date. run resolves to whether the action worked.
export function useModerationAction(): {
  isRunning: boolean
  run: (url: string, options?: ActionOptions) => Promise<boolean>
} {
  const { showFlash } = useFlash()
  const [isRunning, setIsRunning] = useState(false)

  const run = useCallback(
    async (
      url: string,
      { method = 'POST', body = {}, confirm }: ActionOptions = {}
    ) => {
      if (confirm && !window.confirm(confirm)) return false

      setIsRunning(true)
      try {
        const { message } = await fetchJSON<{ message: string }>(url, {
          method,
          body: JSON.stringify(body),
        })
        showFlash('notice', message)
        requestPropsReload(RELOAD_FALLBACK)

        return true
      } catch (thrown) {
        const error = await readError(thrown)

        // Another moderator got there first, which isn't a mistake by this one.
        showFlash(
          error.type === ALREADY_HANDLED ? 'notice' : 'alert',
          error.message
        )
        requestPropsReload()

        return false
      } finally {
        setIsRunning(false)
      }
    },
    [showFlash]
  )

  return { isRunning, run }
}

// fetchJSON throws the response when the API answers with an error.
async function readError(thrown: unknown): Promise<APIError> {
  if (!(thrown instanceof Response))
    return { type: null, message: UNKNOWN_ERROR }

  try {
    const { error } = await thrown.json()

    return { type: error.type, message: error.message || UNKNOWN_ERROR }
  } catch {
    return { type: null, message: UNKNOWN_ERROR }
  }
}
