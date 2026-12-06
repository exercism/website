import { useEffect } from 'react'
import { requestPropsReload } from '@/utils/moderation/reload-props'

// Keeps a moderation page up to date with what other moderators and the system
// do. When the server says something changed, the page loads its props again.
export function useModerationUpdates(): void {
  useEffect(() => {
    let channel: { disconnect: () => void } | null = null
    let isMounted = true

    // The consumer uses window when its module loads, so it is only imported
    // in the browser.
    import('@/channels/moderatorsChannel').then(({ ModeratorsChannel }) => {
      if (!isMounted) return

      channel = new ModeratorsChannel(() => requestPropsReload())
    })

    return () => {
      isMounted = false
      channel?.disconnect()
    }
  }, [])
}
