import { useEffect, useState } from 'react'

const GAP = 16

/**
 * How far above the bottom of the window the forum's toasts sit: 16px, or
 * 16px above the site footer while it is in view, so a toast on a short page
 * isn't over the footer. It starts at 16px on the server and in the first
 * render, then follows the footer as the page scrolls or resizes.
 */
export function useToastOffset(): number {
  const [offset, setOffset] = useState(GAP)

  useEffect(() => {
    let frame = 0
    const update = () => {
      cancelAnimationFrame(frame)
      frame = requestAnimationFrame(() => {
        const footer = document.getElementById('site-footer')
        const top = footer?.getBoundingClientRect().top ?? Infinity
        setOffset(Math.max(GAP, window.innerHeight - top + GAP))
      })
    }
    update()
    window.addEventListener('scroll', update, { passive: true })
    window.addEventListener('resize', update)
    // The page's height changes as posts arrive and as pages change.
    const observer =
      typeof ResizeObserver === 'undefined' ? null : new ResizeObserver(update)
    observer?.observe(document.body)
    return () => {
      cancelAnimationFrame(frame)
      window.removeEventListener('scroll', update)
      window.removeEventListener('resize', update)
      observer?.disconnect()
    }
  }, [])

  return offset
}
