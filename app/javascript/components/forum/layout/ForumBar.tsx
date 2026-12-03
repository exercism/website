import React, { type FormEvent } from 'react'
import { Link, router, usePage } from '@inertiajs/react'
import type { ForumCategory } from '@/components/forum/types'
import { useViewer } from '@/hooks/forum/use-viewer'
import {
  forumPath,
  searchPath,
  type NewThreadDefaults,
} from '@/utils/forum/urls'
import { SearchIcon } from '../icons'
import { NewThreadLink } from './NewThreadLink'
import styles from './ForumBar.module.css'

// The forum's own row below the site header: a link to the forum's front page,
// the search box and the button to start a thread.
export function ForumBar() {
  const defaults = useNewThreadDefaults()

  const handleSearch = (event: FormEvent<HTMLFormElement>) => {
    event.preventDefault()
    const q = String(new FormData(event.currentTarget).get('q') ?? '')
    router.visit(searchPath({ q }))
  }

  return (
    <div className={styles.bar}>
      <div className={`lg-container ${styles.inner}`}>
        <Link href={forumPath()} className={styles.title}>
          Forum
        </Link>
        <form
          action={searchPath()}
          method="get"
          className={styles.search}
          role="search"
          onSubmit={handleSearch}
        >
          <label htmlFor="forum-search" className="sr-only">
            Search the forum
          </label>
          <SearchIcon className={styles.searchIcon} />
          <input
            id="forum-search"
            name="q"
            type="search"
            placeholder="Search the forum"
          />
        </form>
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
