import { useEffect } from 'react'

// Scrolls to the post named in the URL (/forum/t/<slug>/<id>/<post number>).
// Inertia scrolls to the top once it has rendered a page, so this waits a frame.
export function ScrollToPost({ postNumber }: { postNumber: number }) {
  useEffect(() => {
    if (window.location.hash) {
      return
    }
    const frame = requestAnimationFrame(() => {
      document
        .getElementById(`post-${postNumber}`)
        ?.scrollIntoView({ block: 'start' })
    })
    return () => cancelAnimationFrame(frame)
  }, [postNumber])

  return null
}
