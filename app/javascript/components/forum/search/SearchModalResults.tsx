import React, { useEffect, useRef, type MouseEvent } from 'react'
import type { SearchState } from '@/hooks/forum/use-search-results'
import { formatCount } from '@/utils/forum/format'
import { isPlainLeftClick } from '@/utils/forum/plain-click'
import { useAppTranslation } from '@/i18n/useAppTranslation'
import { EmptyState } from '../common/EmptyState'
import { LoadingSpinner } from '../common/LoadingSpinner'
import { Pagination } from '../common/Pagination'
import { SearchIcon } from '../icons'
import { SearchResults } from './SearchResults'
import styles from './SearchModalResults.module.css'

// The results under the search modal's box, a page at a time. Before anything
// is searched for, it says what to do.
export function SearchModalResults({
  state,
  onPageChange,
  onRetry,
  onLeave,
}: {
  state: SearchState | null
  onPageChange: (page: number) => void
  onRetry: () => void
  onLeave: () => void
}) {
  const { t } = useAppTranslation(
    'components/forum/search/SearchModalResults.tsx'
  )
  const root = useRef<HTMLDivElement>(null)
  // The clicked page control can disappear, which would lose the focus, and
  // Escape would stop closing the modal. So the results take it.
  const changePage = (page: number) => {
    root.current?.focus({ preventScroll: true })
    onPageChange(page)
  }
  // Only a change of page has the focus here, and not a search being typed.
  const shown = state?.results
  const hasFailed = state?.failed
  useEffect(() => {
    if (root.current && document.activeElement === root.current) {
      root.current.scrollIntoView({ behavior: 'instant' })
    }
  }, [shown, hasFailed])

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
          title={t('start.title')}
          text={t('start.text')}
        />
      </div>
    )
  }

  const { results, totalCount, page, totalPages, loading, failed } = state

  return (
    <div
      ref={root}
      tabIndex={-1}
      className={styles.results}
      onClickCapture={handleClick}
    >
      {failed && (
        <p role="alert" className={styles.failed}>
          {t('failed')}{' '}
          <button type="button" onClick={onRetry}>
            {t('tryAgain')}
          </button>
        </p>
      )}
      {results.length > 0 && (
        <p role="status" className={styles.count}>
          {t('results', {
            count: totalCount,
            formattedCount: formatCount(totalCount),
          })}
        </p>
      )}
      {results.length === 0 && !loading && !failed && (
        <EmptyState
          Icon={SearchIcon}
          title={t('noMatches.title')}
          text={t('noMatches.text')}
        />
      )}
      {results.length > 0 && <SearchResults results={results} />}
      {loading && results.length === 0 && (
        <LoadingSpinner label={t('searching')} />
      )}
      {results.length > 0 && (
        <div className={`${styles.pages} ${loading ? styles.loading : ''}`}>
          <Pagination
            meta={{ currentPage: page, totalCount, totalPages }}
            onPageChange={changePage}
          />
        </div>
      )}
    </div>
  )
}
