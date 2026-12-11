import type { MouseEvent } from 'react'

// Whether a click on a link should be handled in the page. Middle-clicks and
// clicks with a modifier key open the link in a new tab or window.
export function isPlainLeftClick(event: MouseEvent): boolean {
  return (
    !event.defaultPrevented &&
    event.button === 0 &&
    !event.metaKey &&
    !event.ctrlKey &&
    !event.shiftKey &&
    !event.altKey
  )
}
