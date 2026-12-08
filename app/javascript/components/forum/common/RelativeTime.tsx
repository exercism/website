import React from 'react'
import { useHydrated } from '@/inertia/useHydrated'
import { fromNow, shortFromNow } from '@/utils/time'

// The time since iso, as "5h ago", as "5 hours ago" when long, or as "5h" when
// compact, for a narrow column. The server's text can be minutes old, because
// a signed-out visitor's page can come from a cache. The browser keeps it while
// it hydrates, then puts in its own. The new key makes React replace the
// element. React compares the new text with its own first render, which is
// usually the same, so without the key it would leave the server's text.
export function RelativeTime({
  iso,
  compact = false,
  long = false,
}: {
  iso: string
  compact?: boolean
  long?: boolean
}) {
  const hydrated = useHydrated()
  const text = long ? fromNow(iso) : shortFromNow(iso)

  return (
    <time
      key={hydrated ? 'browser' : 'server'}
      dateTime={iso}
      title={new Date(iso).toUTCString()}
      suppressHydrationWarning
    >
      {compact ? text.replace(/ ago$/, '') : text}
    </time>
  )
}
