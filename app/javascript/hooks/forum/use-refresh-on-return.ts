import { useEffect } from 'react'
import { router } from '@inertiajs/react'

// Going Back to a page restores its props as they were when it was left, so a
// list would still show a thread as unread after it was read. Once a page has
// asked, a listener notes each Back or Forward, and the page reloads the props
// that may have changed when it shows again.
let watching = false
let returned = false

function watchReturns() {
  if (watching) {
    return
  }
  watching = true
  window.addEventListener('popstate', () => {
    returned = true
  })
  // A full page load from Back or Forward restores the saved props too.
  const [navigation] = performance.getEntriesByType?.('navigation') ?? []
  if ((navigation as PerformanceNavigationTiming)?.type === 'back_forward') {
    returned = true
  }
}

export function useRefreshOnReturn(only: string[]): void {
  useEffect(() => {
    watchReturns()
    if (returned) {
      returned = false
      router.reload({ only })
    }
    // The props to reload never change for a page.
    // eslint-disable-next-line react-hooks/exhaustive-deps
  }, [])
}
