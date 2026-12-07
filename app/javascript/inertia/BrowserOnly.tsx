import React from 'react'
import { useHydrated } from './useHydrated'

const NON_BREAKING_SPACE = '\u00a0'

type Props = {
  // The room to keep for the value, as a CSS length. Size it in `ch` to the
  // value's usual length, for example "10ch" for "3 Dec 2026".
  width: string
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
export function BrowserOnly({ width, children, dateTime }: Props): JSX.Element {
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

// A date or time shown in the user's timezone or relative to now, for example
// <LocalTime dateTime={post.postedAt} format={formatDate} width="10ch" />.
export function LocalTime({
  dateTime,
  format,
  width,
}: {
  dateTime: string
  format: (dateTime: string) => string
  width: string
}): JSX.Element {
  return (
    <BrowserOnly width={width} dateTime={dateTime}>
      {() => format(dateTime)}
    </BrowserOnly>
  )
}
