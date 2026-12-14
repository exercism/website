import React, { type MouseEvent } from 'react'
import { openNewThreadModal } from '@/hooks/forum/use-new-thread-modal'
import { useViewer } from '@/hooks/forum/use-viewer'
import { isPlainLeftClick } from '@/utils/forum/plain-click'
import { newThreadPath, type NewThreadDefaults } from '@/utils/forum/urls'
import { useAppTranslation } from '@/i18n/useAppTranslation'
import { preloadMarkdownEditor } from '../composer/MarkdownEditor'
import { MessagesIcon, PencilIcon } from '../icons'
import styles from './NewThreadLink.module.css'

/**
 * A link to the new-thread page. A plain click opens the composer over the
 * current page instead. A visitor who can't post yet follows the link, and the
 * page sends them to sign in or to onboarding first.
 */
export function NewThreadLink({
  wide = false,
  ...defaults
}: NewThreadDefaults & {
  // Across the bar with its words on a phone, in place of the pencil.
  wide?: boolean
}) {
  const { t } = useAppTranslation('components/forum/layout/NewThreadLink.tsx')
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
      className={`btn-primary btn-s ${styles.link} ${wide ? styles.wide : ''}`}
      data-shortcut="new-thread"
      onClick={handleClick}
      // The composer's editor loads while the pointer is on its way.
      onPointerEnter={viewer?.isOnboarded ? preloadMarkdownEditor : undefined}
      onFocus={viewer?.isOnboarded ? preloadMarkdownEditor : undefined}
    >
      <MessagesIcon className={styles.icon} />
      {/* A phone shows only a pencil (see the styles). */}
      <PencilIcon className={styles.pencil} />
      {t('startNewThread')}
    </a>
  )
}
