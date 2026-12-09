import { useCallback, useState } from 'react'
import { fetchJSON } from '@/utils/fetch-json'

type Method = 'GET' | 'POST' | 'PATCH' | 'DELETE'

// Sends one request to the messages API, and keeps track of whether it is
// running and the error it gave. send resolves to the response, or null if it
// failed. An error's message comes from the API if it gave one, and
// otherwise it is the fallback.
export function useConversationRequest(fallbackError: string): {
  isSending: boolean
  error: string | null
  clearError: () => void
  send: <T>(
    url: string,
    method: Method,
    body?: Record<string, unknown>
  ) => Promise<T | null>
} {
  const [isSending, setIsSending] = useState(false)
  const [error, setError] = useState<string | null>(null)

  const send = useCallback(
    async <T>(
      url: string,
      method: Method,
      body?: Record<string, unknown>
    ): Promise<T | null> => {
      setIsSending(true)
      setError(null)
      try {
        return await fetchJSON<T>(url, {
          method,
          body: body ? JSON.stringify(body) : undefined,
        })
      } catch (thrown) {
        setError(await readError(thrown, fallbackError))
        return null
      } finally {
        setIsSending(false)
      }
    },
    [fallbackError]
  )

  const clearError = useCallback(() => setError(null), [])

  return { isSending, error, clearError, send }
}

// fetchJSON throws the response when the API answers with an error.
async function readError(thrown: unknown, fallback: string): Promise<string> {
  if (!(thrown instanceof Response)) return fallback

  try {
    const { error } = await thrown.json()
    return error?.message || fallback
  } catch {
    return fallback
  }
}
