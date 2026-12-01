import React, { type MouseEvent } from 'react'
import { openNewThreadModal } from '@/hooks/forum/use-new-thread-modal'
import { useViewer } from '@/hooks/forum/use-viewer'
import { isPlainLeftClick } from '@/utils/forum/plain-click'
import { newThreadPath } from '@/utils/forum/urls'

/**
 * A link to the new-thread page. A plain click opens the composer over the
 * current page instead. A visitor who can't post yet follows the link, and the
 * page sends them to sign in or to onboarding first.
 */
export function NewThreadLink({ categoryId }: { categoryId?: number }) {
  const viewer = useViewer()

  const handleClick = (event: MouseEvent<HTMLAnchorElement>) => {
    if (!viewer?.is_onboarded || !isPlainLeftClick(event)) {
      return
    }
    event.preventDefault()
    openNewThreadModal(categoryId)
  }

  return (
    <a
      href={newThreadPath(categoryId ? { id: categoryId } : undefined)}
      className="btn-primary btn-xs"
      onClick={handleClick}
    >
      New thread
    </a>
  )
}
