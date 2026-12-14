import React from 'react'
import type { MouseEvent, ReactNode } from 'react'
import {
  openReplyDock,
  type ReplyDockTarget,
} from '@/hooks/forum/use-reply-dock'
import { useViewer } from '@/hooks/forum/use-viewer'
import { isPlainLeftClick } from '@/utils/forum/plain-click'
import { replyPath } from '@/utils/forum/urls'
import { preloadMarkdownEditor } from '../composer/MarkdownEditor'

interface ReplyLinkProps {
  target: ReplyDockTarget
  className?: string
  // The link's data-shortcut, for useForumShortcuts.
  shortcut?: 'reply' | 'reply-to-thread'
  children: ReactNode
}

/**
 * A link to the standalone reply page. A plain click opens the docked composer
 * over the thread instead. Middle-clicks, modifier clicks and "Open in new
 * tab" still follow the link. So does a visitor who can't post yet, and the
 * page sends them to sign in or to onboarding first.
 */
export function ReplyLink({
  target,
  className,
  shortcut,
  children,
}: ReplyLinkProps) {
  const viewer = useViewer()

  const handleClick = (event: MouseEvent<HTMLAnchorElement>) => {
    if (!viewer?.isOnboarded || !isPlainLeftClick(event)) {
      return
    }
    event.preventDefault()
    openReplyDock(target)
  }

  return (
    <a
      href={replyPath(target.thread, target.replyTo?.number)}
      className={className}
      data-shortcut={shortcut}
      onClick={handleClick}
      // The composer's editor loads while the pointer is on its way.
      onPointerEnter={viewer?.isOnboarded ? preloadMarkdownEditor : undefined}
      onFocus={viewer?.isOnboarded ? preloadMarkdownEditor : undefined}
    >
      {children}
    </a>
  )
}
