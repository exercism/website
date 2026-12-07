import React, { type MouseEvent, type ReactNode } from 'react'
import { Link } from '@inertiajs/react'
import { jumpToPost } from '@/utils/forum/jump-to-post'
import { THREAD_POSTS_PROPS } from '@/utils/forum/partial-reloads'
import { isPlainLeftClick } from '@/utils/forum/plain-click'
import { threadPath } from '@/utils/forum/urls'

interface PostLinkProps {
  thread: { id: number; slug: string }
  number: number
  className?: string
  children: ReactNode
}

// A link to another post in the thread. If the post is on this page, a plain
// click scrolls to it. Otherwise the link loads the page that has it.
export function PostLink({
  thread,
  number,
  className,
  children,
}: PostLinkProps) {
  const handleClick = (event: MouseEvent<Element>) => {
    if (isPlainLeftClick(event) && jumpToPost(number)) {
      event.preventDefault()
    }
  }

  return (
    <Link
      href={threadPath(thread, number)}
      only={THREAD_POSTS_PROPS}
      className={className}
      onClick={handleClick}
    >
      {children}
    </Link>
  )
}
