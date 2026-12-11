import type { MouseEvent } from 'react'
import { isPlainLeftClick } from './plain-click'

// Room left between the target and the edge of the visible area.
const GAP = 16

export type FootnoteClasses = Record<'footnoteJumped', string>

// A footnote's number links to its note, and the note's ↩ links back to the
// number. The browser would scroll the target to the top of the window, which
// loses the reader's place when the target was already on screen. Instead, the
// page moves only as far as it takes to show the target, and the target is
// highlighted for a moment. The link is looked up in the post it was clicked
// in, so a footnote never jumps to another post's note.
export function handleFootnoteClick(
  event: MouseEvent,
  content: HTMLElement,
  classes: FootnoteClasses
): void {
  if (!isPlainLeftClick(event)) {
    return
  }
  const href = (event.target as Element)
    .closest('a[href^="#user-content-"]')
    ?.getAttribute('href')
  const target = href && findFootnote(content, href)
  if (!target) {
    return
  }

  event.preventDefault()
  // Inertia keeps the page in the history entry's state, so the state stays.
  window.history.replaceState(window.history.state, '', `#${target.id}`)
  const distance = distanceToReveal(target.getBoundingClientRect(), {
    top: visibleTop(),
    bottom: visibleBottom(),
  })
  if (distance !== 0) {
    window.scrollBy({ top: distance, behavior: scrollBehavior() })
  }
  highlightFootnote(target, classes)
}

// A link from elsewhere to a footnote, such as one copied from the address
// bar, is scrolled to by the browser, and highlighted here.
export function highlightFootnoteInUrl(
  content: HTMLElement,
  classes: FootnoteClasses
): void {
  const target = findFootnote(content, window.location.hash)
  if (target) {
    highlightFootnote(target, classes)
  }
}

function findFootnote(content: HTMLElement, hash: string): HTMLElement | null {
  if (!hash.startsWith('#user-content-')) {
    return null
  }
  const id = decodeURIComponent(hash.slice(1))
  return content.querySelector<HTMLElement>(`[id="${CSS.escape(id)}"]`)
}

function highlightFootnote(target: HTMLElement, classes: FootnoteClasses) {
  // The number's <a> is small, so its <sup> is highlighted instead.
  const highlighted =
    target.parentElement?.tagName === 'SUP' ? target.parentElement : target
  highlighted.classList.remove(classes.footnoteJumped)
  // Reading the layout restarts the animation if it is already running.
  void highlighted.offsetWidth
  highlighted.classList.add(classes.footnoteJumped)
}

// How far the page must scroll to bring a box fully into the visible area:
// 0 if it is already there, otherwise just far enough to show it at the
// nearest edge. A box taller than the area is shown from its top.
export function distanceToReveal(
  box: { top: number; bottom: number },
  area: { top: number; bottom: number }
): number {
  const top = area.top + GAP
  const bottom = area.bottom - GAP
  if (box.top >= top && box.bottom <= bottom) {
    return 0
  }
  if (box.top < top || box.bottom - box.top > bottom - top) {
    return box.top - top
  }
  return box.bottom - bottom
}

// The site header is sticky on small screens and scrolls away on large ones.
function visibleTop(): number {
  const header = document.getElementById('site-header')
  if (!header) {
    return 0
  }
  const position = getComputedStyle(header).position
  if (position !== 'sticky' && position !== 'fixed') {
    return 0
  }
  return Math.max(0, header.getBoundingClientRect().bottom)
}

// The reply dock covers the bottom of the window while it is open.
function visibleBottom(): number {
  const dock = document.querySelector('[data-reply-dock]')
  return dock ? dock.getBoundingClientRect().top : window.innerHeight
}

function scrollBehavior(): ScrollBehavior {
  return window.matchMedia?.('(prefers-reduced-motion: reduce)').matches
    ? 'auto'
    : 'smooth'
}
