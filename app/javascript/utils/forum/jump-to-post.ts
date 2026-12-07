// Outlines a post for a moment. Post.module.css has the animation.
export function highlightPost(post: HTMLElement): void {
  delete post.dataset.jumped
  // Reading the layout restarts the animation if it is already running.
  void post.offsetWidth
  post.dataset.jumped = 'true'
}

// Scrolls to a post and outlines it. Returns false if it isn't on this page.
export function jumpToPost(number: number): boolean {
  const post = document.getElementById(`post-${number}`)
  if (!post) {
    return false
  }
  const reduceMotion = window.matchMedia?.(
    '(prefers-reduced-motion: reduce)'
  ).matches
  post.scrollIntoView({
    behavior: reduceMotion ? 'auto' : 'smooth',
    block: 'start',
  })
  highlightPost(post)
  return true
}
