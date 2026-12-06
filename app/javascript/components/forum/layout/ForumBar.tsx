import React from 'react'
import { usePage } from '@inertiajs/react'
import type { ForumCategory } from '@/components/forum/types'
import { useViewer } from '@/hooks/forum/use-viewer'
import type { NewThreadDefaults } from '@/utils/forum/urls'
import { Breadcrumbs } from './Breadcrumbs'
import { NewThreadLink } from './NewThreadLink'
import { QuickSearch } from './QuickSearch'
import { useForumCrumbs } from './use-forum-crumbs'
import styles from './ForumBar.module.css'

// The forum's own row below the site header: the trail from the forum's front
// page to this page, the search box and the button to start a thread.
export function ForumBar() {
  const defaults = useNewThreadDefaults()
  const crumbs = useForumCrumbs()

  return (
    <div className={styles.bar}>
      <div className={`lg-container ${styles.inner}`}>
        <Breadcrumbs crumbs={crumbs} className={styles.crumbs} />
        <QuickSearch />
        <div className={styles.action}>
          <NewThreadLink {...defaults} />
        </div>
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
