import React from 'react'
import { usePage } from '@inertiajs/react'
import type { ForumCategory } from '@/components/forum/types'
import { useViewer } from '@/hooks/forum/use-viewer'
import type { NewThreadDefaults } from '@/utils/forum/urls'
import { NewThreadLink } from './NewThreadLink'
import { QuickSearch } from './QuickSearch'
import styles from './ForumActions.module.css'

// The search box and the button to start a thread, beside the thread list's
// tabs.
export function ForumActions({ className = '' }: { className?: string }) {
  const defaults = useNewThreadDefaults()

  return (
    <div className={`${styles.actions} ${className}`}>
      <QuickSearch />
      <div className={styles.button}>
        <NewThreadLink {...defaults} />
      </div>
    </div>
  )
}

// On a thread list, a new thread starts in the list's category and track,
// unless only moderators can start threads there.
function useNewThreadDefaults(): NewThreadDefaults {
  const page = usePage<{
    category?: ForumCategory | null
    track?: string | null
  }>()
  const viewer = useViewer()
  if (page.component !== 'Forum/Threads/Index') return {}

  const { category, track } = page.props
  if (!category) return {}
  if (category.isModeratorsOnlyThreads && !viewer?.isModerator) return {}
  return {
    categoryId: category.id,
    trackSlug: track && track !== 'general' ? track : undefined,
  }
}
