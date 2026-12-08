import React from 'react'
import { fromNow, timeFormat } from '@/utils/time'
import { useHydrated } from './useHydrated'

const NON_BREAKING_SPACE = '\u00a0'
const DEFAULT_WIDTH = '5ch'

type Props = {
  // The room to keep for the value, as a CSS length. Size it in `ch` to the
  // value's usual length, for example "10ch" for "3 Dec 2026". Defaults to
  // "5ch".
  width?: string
  // Renders the value. It only runs in the browser, after hydration.
  children: () => React.ReactNode
  // Set this when the value is a date or time, to render a <time> element.
  dateTime?: string
}

// Shows a value that only the browser can work out, such as a date in the
// user's timezone, a relative time or something from localStorage. The server
// doesn't know it, so the server and the browser's first render both show an
// empty box of the given width, and the value fills the box once the page has
// hydrated. The box keeps its width, so nothing around it moves.
export function BrowserOnly({
  width = DEFAULT_WIDTH,
  children,
  dateTime,
}: Props): JSX.Element {
  const hydrated = useHydrated()
  const style = { display: 'inline-block', minWidth: width }
  const content = hydrated ? children() : NON_BREAKING_SPACE

  return dateTime === undefined ? (
    <span style={style}>{content}</span>
  ) : (
    <time dateTime={dateTime} style={style}>
      {content}
    </time>
  )
}

// Each format has the width its values usually need, in `ch`, so the box
// keeps its room until the value appears. Formats with letters in them are a
// little narrower than one `ch` a character.
const FORMATS = {
  // "Aug 2023"
  monthYear: { width: '7ch', format: (t: string) => timeFormat(t, 'MMM YYYY') },
  // "3 Dec 2026"
  date: { width: '10ch', format: (t: string) => timeFormat(t, 'D MMM YYYY') },
  // "3 Dec 2026, 08:56"
  dateTime: {
    width: '15ch',
    format: (t: string) => timeFormat(t, 'D MMM YYYY, HH:mm'),
  },
  // "3 days ago" or "a few seconds ago"
  fromNow: { width: '11ch', format: (t: string) => fromNow(t) },
}

export type LocalTimeFormat = keyof typeof FORMATS

// A date or time shown in the user's timezone or relative to now, for example
// <LocalTime dateTime={post.postedAt} format="date" />.
export function LocalTime({
  dateTime,
  format,
}: {
  dateTime: string
  format: LocalTimeFormat
}): JSX.Element {
  const { width, format: formatter } = FORMATS[format]

  return (
    <BrowserOnly width={width} dateTime={dateTime}>
      {() => formatter(dateTime)}
    </BrowserOnly>
  )
}
