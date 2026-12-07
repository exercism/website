import { useEffect } from 'react'
import { highlightPost } from '@/utils/forum/jump-to-post'

// Scrolls to, and outlines, the post named in the URL (/forum/t/<slug>/<id>/<post number>).
// Inertia scrolls to the top once it has rendered a page, so this waits a frame.
export function ScrollToPost({ postNumber }: { postNumber: number }) {
  useEffect(() => {
    if (window.location.hash) {
      return
    }
    const frame = requestAnimationFrame(() => {
      const post = document.getElementById(`post-${postNumber}`)
      if (post) {
        post.scrollIntoView({ block: 'start' })
        highlightPost(post)
      }
    })
    return () => cancelAnimationFrame(frame)
  }, [postNumber])

  return null
}
