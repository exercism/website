import React from 'react'
import { useHydrated } from '@/inertia/useHydrated'
import { localisedDayjs } from '@/utils/dayjs-locale'
import { DEFAULT_LOCALE, pageLocale } from '@/utils/page-locale'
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

  return (
    <time
      key={hydrated ? 'browser' : 'server'}
      dateTime={iso}
      title={fullTime(iso)}
      suppressHydrationWarning
    >
      {compact
        ? compactFromNow(iso, long)
        : long
        ? fromNow(iso)
        : shortFromNow(iso)}
    </time>
  )
}

// English drops " ago" from its short form ("5h"). Other locales have no short
// form, so they use dayjs's own wording without the suffix ("5 Stunden").
function compactFromNow(iso: string, long: boolean): string {
  if (pageLocale() !== DEFAULT_LOCALE) {
    return localisedDayjs(iso).fromNow(true)
  }
  return (long ? fromNow(iso) : shortFromNow(iso)).replace(/ ago$/, '')
}

// "Tue, 08 Dec 2026 09:00:00 GMT" in English, and the locale's own long date
// and time in UTC elsewhere.
function fullTime(iso: string): string {
  const locale = pageLocale()
  if (locale === DEFAULT_LOCALE) {
    return new Date(iso).toUTCString()
  }
  return new Date(iso).toLocaleString(locale, {
    dateStyle: 'full',
    timeStyle: 'long',
    timeZone: 'UTC',
  })
}
