import React from 'react'
import { usePage } from '@inertiajs/react'
import type { ForumCategory, ForumExercise } from '@/components/forum/types'
import { useSearchScope } from '@/hooks/forum/use-search-scope'
import { useViewer } from '@/hooks/forum/use-viewer'
import type { NewThreadDefaults } from '@/utils/forum/urls'
import { NewThreadLink } from './NewThreadLink'
import { QuickSearch } from '../search/QuickSearch'
import styles from './ForumActions.module.css'

// The search box and the button to start a thread, in the breadcrumbs' row.
export function ForumActions({ className = '' }: { className?: string }) {
  const defaults = useNewThreadDefaults()
  const scope = useSearchScope()

  return (
    <div className={`${styles.actions} ${className}`}>
      <QuickSearch scope={scope} />
      <span className={styles.divider} aria-hidden="true" />
      <div className={styles.button}>
        <NewThreadLink {...defaults} />
      </div>
    </div>
  )
}

// On a thread list, a new thread starts in the list's category, track and
// exercise, unless only moderators can start threads there.
function useNewThreadDefaults(): NewThreadDefaults {
  const page = usePage<{
    category?: ForumCategory | null
    track?: string | null
    exercise?: ForumExercise | null
  }>()
  const viewer = useViewer()
  if (page.component !== 'Forum/Threads/Index') return {}

  const { category, track, exercise } = page.props
  if (!category) return {}
  if (category.isModeratorsOnlyThreads && !viewer?.isModerator) return {}
  return {
    categoryId: category.id,
    trackSlug: track && track !== 'general' ? track : undefined,
    exerciseSlug: exercise?.slug,
  }
}
