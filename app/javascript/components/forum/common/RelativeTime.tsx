import React from 'react'
import { shortFromNow } from '@/utils/time'

// The text depends on the current time, so the browser's can differ from the server's.
// When compact, for a narrow column, it says "5h" in place of "5h ago".
export function RelativeTime({
  iso,
  compact = false,
}: {
  iso: string
  compact?: boolean
}) {
  const text = shortFromNow(iso)

  return (
    <time
      dateTime={iso}
      title={new Date(iso).toUTCString()}
      suppressHydrationWarning
    >
      {compact ? text.replace(/ ago$/, '') : text}
    </time>
  )
}
