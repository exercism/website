import { router } from '@inertiajs/react'

// Each reload is a request to the page's controller, and counts toward the
// user's limit of 60 requests a minute. So reloads are at least this far apart.
const MIN_GAP = 1000

let timer: ReturnType<typeof setTimeout> | null = null
let scheduledAt = 0
let lastReloadAt = 0

// Loads the current moderation page's props again, after the delay. Several
// requests close together make one reload, at the earliest time any of them
// asked for.
export function requestPropsReload(delay = 0): void {
  const at = Math.max(Date.now() + delay, lastReloadAt + MIN_GAP)
  if (timer !== null && scheduledAt <= at) return

  if (timer !== null) clearTimeout(timer)
  scheduledAt = at
  timer = setTimeout(reloadProps, at - Date.now())
}

function reloadProps(): void {
  timer = null
  lastReloadAt = Date.now()

  // The head tags don't change. Everything else might have, including the
  // counts in the sidebar.
  router.reload({ except: ['meta'] })
}
