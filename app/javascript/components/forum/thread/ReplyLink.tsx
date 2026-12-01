import React from 'react'
import type { MouseEvent, ReactNode } from 'react'
import {
  openReplyDock,
  type ReplyDockTarget,
} from '@/hooks/forum/use-reply-dock'
import { useViewer } from '@/hooks/forum/use-viewer'
import { isPlainLeftClick } from '@/utils/forum/plain-click'
import { replyPath } from '@/utils/forum/urls'

interface ReplyLinkProps {
  target: ReplyDockTarget
  className?: string
  children: ReactNode
}

/**
 * A link to the standalone reply page. A plain click opens the docked composer
 * over the thread instead. Middle-clicks, modifier clicks and "Open in new
 * tab" still follow the link. So does a visitor who can't post yet, and the
 * page sends them to sign in or to onboarding first.
 */
export function ReplyLink({ target, className, children }: ReplyLinkProps) {
  const viewer = useViewer()

  const handleClick = (event: MouseEvent<HTMLAnchorElement>) => {
    if (!viewer?.is_onboarded || !isPlainLeftClick(event)) {
      return
    }
    event.preventDefault()
    openReplyDock(target)
  }

  return (
    <a
      href={replyPath(target.thread, target.replyTo?.number)}
      className={className}
      onClick={handleClick}
    >
      {children}
    </a>
  )
}
