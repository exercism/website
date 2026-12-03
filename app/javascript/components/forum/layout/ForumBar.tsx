import React, { type FormEvent } from 'react'
import { Link, router } from '@inertiajs/react'
import { forumPath, searchPath } from '@/utils/forum/urls'
import { NewThreadLink } from './NewThreadLink'
import styles from './ForumBar.module.css'

// The forum's own row below the site header: a link to the forum's front page,
// the search box and the button to start a thread.
export function ForumBar() {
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
          <input
            id="forum-search"
            name="q"
            type="search"
            placeholder="Search the forum"
          />
        </form>
        <NewThreadLink />
      </div>
    </div>
  )
}
