import React, {
  useEffect,
  useRef,
  useState,
  type FormEvent,
  type MouseEvent,
} from 'react'
import { usePage } from '@inertiajs/react'
import { Modal } from '@/components/modals/Modal'
import {
  useSearchResults,
  type SearchState,
} from '@/hooks/forum/use-search-results'
import { pluralize } from '@/utils/forum/format'
import { isPlainLeftClick } from '@/utils/forum/plain-click'
import { takeFilters } from '@/utils/forum/search-query'
import { EmptyState } from '../common/EmptyState'
import { LoadingSpinner } from '../common/LoadingSpinner'
import { CloseIcon, SearchIcon, SlidersIcon } from '../icons'
import theme from '../layout/ForumTheme.module.css'
import { FilterFields } from './FilterFields'
import { removesBubble, SearchBubbles } from './SearchBubbles'
import { SearchResults } from './SearchResults'
import styles from './SearchFiltersModal.module.css'

const DEBOUNCE_MS = 500

interface SearchFiltersModalProps {
  // The search it opens with, which can have filters in it.
  initialText: string
  // The filter of the category being read, if there is one.
  thisCategory?: string
  onClose: () => void
}

/**
 * A search's results, over any forum page. The filters are in a drawer under the
 * search box, which the filters icon opens and closes. The results follow every
 * change to the search, after a pause.
 * Render it only while it is open.
 */
export function SearchFiltersModal({
  initialText,
  thisCategory,
  onClose,
}: SearchFiltersModalProps) {
  // The filters are bubbles before the text. The fields below read and write both.
  const [{ filters, text }, setSearch] = useState(() =>
    takeFilters(initialText, true)
  )
  const query = [...filters, text].join(' ')
  const setQuery = (next: string) => setSearch(takeFilters(next, true))
  const [showFilters, setShowFilters] = useState(false)
  const input = useRef<HTMLInputElement>(null)
  const version = usePage().version
  const { state, search, showMore, clear } = useSearchResults(version)

  // Any change to the search, by typing or with the fields, searches again after
  // a pause. Opening the modal searches straight away.
  const current = query.trim()
  const searched = useRef<string | null>(null)
  // The bar in the box shows through the pause as well as the request.
  const [waiting, setWaiting] = useState(false)
  const run = (q: string) => {
    setWaiting(false)
    searched.current = q
    if (q) {
      search(q)
    } else {
      clear()
    }
  }
  useEffect(() => {
    if (searched.current === null) {
      run(current)
      return
    }
    if (current === searched.current) {
      setWaiting(false)
      return
    }
    setWaiting(true)
    const timer = setTimeout(() => {
      if (current !== searched.current) {
        run(current)
      }
    }, DEBOUNCE_MS)
    return () => clearTimeout(timer)
    // run is a new function on every render.
    // eslint-disable-next-line react-hooks/exhaustive-deps
  }, [current])

  const handleSubmit = (event: FormEvent<HTMLFormElement>) => {
    event.preventDefault()
    // A filter at the end of the text is finished too.
    const taken = takeFilters(query, true)
    setSearch(taken)
    run([...taken.filters, taken.text].join(' ').trim())
    setShowFilters(false)
  }

  const removeBubble = (bubble: string) => {
    setSearch({ filters: filters.filter((filter) => filter !== bubble), text })
    input.current?.focus()
  }

  return (
    <Modal
      open
      onClose={onClose}
      className={styles.overlay}
      ReactModalClassName={`${styles.modal} ${theme.theme}`}
      aria={{ labelledby: 'search-filters-title' }}
    >
      <form role="search" onSubmit={handleSubmit}>
        <header className={styles.header}>
          <h2 id="search-filters-title" className={styles.title}>
            Search the forum
          </h2>
          <button
            type="button"
            className={styles.close}
            title="Close"
            aria-label="Close"
            onClick={onClose}
          >
            <CloseIcon />
          </button>
        </header>
        <label htmlFor="search-filters-text" className="sr-only">
          Search for
        </label>
        <div className={styles.field}>
          <button
            type="submit"
            className={styles.submit}
            title="Search"
            aria-label="Search"
          >
            <SearchIcon />
          </button>
          <SearchBubbles
            className={styles.bubbles}
            filters={filters}
            thisCategory={thisCategory}
            onRemove={removeBubble}
          />
          <input
            id="search-filters-text"
            ref={input}
            type="search"
            className={styles.input}
            placeholder={
              filters.length > 0 ? 'Search' : 'Search threads and posts'
            }
            autoComplete="off"
            autoFocus
            value={text}
            onChange={(event) => {
              const taken = takeFilters(event.target.value)
              setSearch({
                filters: [...new Set([...filters, ...taken.filters])],
                text: taken.text,
              })
            }}
            onKeyDown={(event) => {
              if (removesBubble(event) && filters.length > 0) {
                event.preventDefault()
                removeBubble(filters[filters.length - 1])
              }
            }}
          />
          <div className={styles.buttons}>
            {query !== '' && (
              <button
                type="button"
                title="Clear the search"
                aria-label="Clear the search"
                onClick={() => {
                  setQuery('')
                  run('')
                  input.current?.focus()
                }}
              >
                <CloseIcon />
              </button>
            )}
            <button
              type="button"
              title={showFilters ? 'Hide the filters' : 'Show the filters'}
              aria-label="Filters"
              aria-expanded={showFilters}
              aria-controls="search-filters-drawer"
              onClick={() => setShowFilters(!showFilters)}
            >
              <SlidersIcon />
            </button>
          </div>
          <span className={styles.track} aria-hidden="true">
            <span
              className={`${styles.progress} ${
                waiting || state?.loading ? styles.searching : ''
              }`}
            />
          </span>
        </div>
        <div
          id="search-filters-drawer"
          className={`${styles.drawer} ${showFilters ? styles.open : ''}`}
          inert={!showFilters}
        >
          <div className={styles.drawerInner}>
            <div className={styles.filters}>
              <FilterFields value={query} onChange={setQuery} />
            </div>
          </div>
        </div>
        {state && (
          <Results
            state={state}
            onShowMore={showMore}
            onRetry={() => run(current)}
            onLeave={onClose}
          />
        )}
        {!state && !showFilters && (
          <div className={styles.results}>
            <EmptyState
              Icon={SearchIcon}
              title="Search threads and posts"
              text="Type some words, or choose some filters."
            />
          </div>
        )}
      </form>
    </Modal>
  )
}

function Results({
  state,
  onShowMore,
  onRetry,
  onLeave,
}: {
  state: SearchState
  onShowMore: () => void
  onRetry: () => void
  onLeave: () => void
}) {
  const { results, totalCount, page, totalPages, loading, failed } = state

  // A link in the results goes to its page, without the modal over it. This runs
  // before the link's own handler, which cancels the click.
  const handleClick = (event: MouseEvent<HTMLDivElement>) => {
    if (isPlainLeftClick(event) && (event.target as Element).closest('a')) {
      onLeave()
    }
  }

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
