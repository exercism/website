import { useEffect } from 'react'
import { highlightPost } from '@/utils/forum/jump-to-post'

// Scrolls to, and outlines, the post named in the URL (/forum/t/<slug>/<id>/<post number>).
// Inertia scrolls to the top once it has rendered a page, so this waits a frame.
// If the post was deleted, the server sends the page where it was, and this
// scrolls to the post that came after it, or to the page's last post.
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
        return
      }
      nearestPost(postNumber)?.scrollIntoView({ block: 'start' })
    })
    return () => cancelAnimationFrame(frame)
  }, [postNumber])

  return null
}

function nearestPost(postNumber: number): HTMLElement | undefined {
  const posts = Array.from(
    document.querySelectorAll<HTMLElement>('article[data-post-number]')
  )
  return (
    posts.find((post) => Number(post.dataset.postNumber) > postNumber) ??
    posts.at(-1)
  )
}
