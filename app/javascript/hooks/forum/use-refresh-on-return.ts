import { useEffect } from 'react'
import { router } from '@inertiajs/react'

// Going Back to a page restores its props as they were when it was left, so a
// list would still show a thread as unread after it was read. When Back or
// Forward restores the page that is showing, it reloads the props that reading
// can change. Pass only those: reloading the list itself after the browser has
// restored the scroll position could reorder it under the reader.
//
// The page mounts after the restoring visit has finished, so a listener started
// at module load remembers how the latest visit arrived. A later link click
// replaces that, which stops a list opened by a click from reloading.
let latestVisitWasHistory = false
let listening = false
let fullLoadChecked = false

function listen() {
  if (listening) {
    return
  }
  listening = true
  router.on('navigate', (event) => {
    latestVisitWasHistory = event.detail.type === 'history'
  })
}

// A full page load from Back or Forward restores the saved props too.
function loadedFromHistory(): boolean {
  if (fullLoadChecked) {
    return false
  }
  fullLoadChecked = true
  const [navigation] = performance.getEntriesByType?.('navigation') ?? []
  return (navigation as PerformanceNavigationTiming)?.type === 'back_forward'
}

export function useRefreshOnReturn(only: string[]): void {
  useEffect(() => {
    listen()
    if (latestVisitWasHistory || loadedFromHistory()) {
      latestVisitWasHistory = false
      router.reload({ only })
    }
    // Back to another list page with this one still mounted.
    return router.on('navigate', (event) => {
      if (event.detail.type === 'history') {
        router.reload({ only })
      }
    })
    // The props to reload never change for a page.
    // eslint-disable-next-line react-hooks/exhaustive-deps
  }, [])
}
