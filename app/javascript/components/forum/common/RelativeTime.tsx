import React from 'react'
import { shortFromNow } from '@/utils/time'

// The text depends on the current time, so the browser's can differ from the server's.
export function RelativeTime({ iso }: { iso: string }) {
  return (
    <time
      dateTime={iso}
      title={new Date(iso).toUTCString()}
      suppressHydrationWarning
    >
      {shortFromNow(iso)}
    </time>
  )
}
