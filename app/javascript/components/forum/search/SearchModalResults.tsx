import React, { type MouseEvent } from 'react'
import type { SearchState } from '@/hooks/forum/use-search-results'
import { pluralize } from '@/utils/forum/format'
import { isPlainLeftClick } from '@/utils/forum/plain-click'
import { EmptyState } from '../common/EmptyState'
import { LoadingSpinner } from '../common/LoadingSpinner'
import { SearchIcon } from '../icons'
import { SearchResults } from './SearchResults'
import styles from './SearchModalResults.module.css'

// The results under the search modal's box, a page at a time. Before anything
// is searched for, it says what to do.
export function SearchModalResults({
  state,
  onShowMore,
  onRetry,
  onLeave,
}: {
  state: SearchState | null
  onShowMore: () => void
  onRetry: () => void
  onLeave: () => void
}) {
  // A link in the results goes to its page, without the modal over it. This runs
  // before the link's own handler, which cancels the click.
  const handleClick = (event: MouseEvent<HTMLDivElement>) => {
    if (isPlainLeftClick(event) && (event.target as Element).closest('a')) {
      onLeave()
    }
  }

  if (!state) {
    return (
      <div className={styles.results}>
        <EmptyState
          Icon={SearchIcon}
          title="Search threads and posts"
          text="Type some words, or choose some filters."
        />
      </div>
    )
  }

  const { results, totalCount, page, totalPages, loading, failed } = state

  return (
    <div className={styles.results} onClickCapture={handleClick}>
      {failed && (
        <p role="alert" className={styles.failed}>
          We couldn&apos;t load the results.{' '}
          <button type="button" onClick={onRetry}>
            Try again
          </button>
        </p>
      )}
      {results.length > 0 && (
        <p role="status" className={styles.count}>
          {pluralize(totalCount, 'result')}
        </p>
      )}
      {results.length === 0 && !loading && !failed && (
        <EmptyState
          Icon={SearchIcon}
          title="No matches found"
          text="Try fewer words or fewer filters."
        />
      )}
      {results.length > 0 && <SearchResults results={results} />}
      {loading && results.length === 0 && <LoadingSpinner label="Searching" />}
      {!loading && page < totalPages && (
        <button
          type="button"
          className={`btn-default btn-s ${styles.more}`}
          onClick={onShowMore}
        >
          Show more
        </button>
      )}
    </div>
  )
}
