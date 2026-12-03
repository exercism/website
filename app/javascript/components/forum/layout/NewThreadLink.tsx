import React, { type MouseEvent } from 'react'
import { openNewThreadModal } from '@/hooks/forum/use-new-thread-modal'
import { useViewer } from '@/hooks/forum/use-viewer'
import { isPlainLeftClick } from '@/utils/forum/plain-click'
import { newThreadPath, type NewThreadDefaults } from '@/utils/forum/urls'
import { preloadMarkdownEditor } from '../composer/MarkdownEditor'

/**
 * A link to the new-thread page. A plain click opens the composer over the
 * current page instead. A visitor who can't post yet follows the link, and the
 * page sends them to sign in or to onboarding first.
 */
export function NewThreadLink(defaults: NewThreadDefaults) {
  const viewer = useViewer()

  const handleClick = (event: MouseEvent<HTMLAnchorElement>) => {
    if (!viewer?.isOnboarded || !isPlainLeftClick(event)) {
      return
    }
    event.preventDefault()
    openNewThreadModal(defaults)
  }

  return (
    <a
      href={newThreadPath(defaults)}
      className="btn-primary btn-xs"
      onClick={handleClick}
      // The composer's editor loads while the pointer is on its way.
      onPointerEnter={viewer?.isOnboarded ? preloadMarkdownEditor : undefined}
      onFocus={viewer?.isOnboarded ? preloadMarkdownEditor : undefined}
    >
      New thread
    </a>
  )
}
