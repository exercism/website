import React, {
  useEffect,
  useRef,
  useState,
  type FormEvent,
  type MouseEvent,
} from 'react'
import { usePage } from '@inertiajs/react'
import { Modal } from '@/components/modals/Modal'
import type { SearchIndexProps } from '@/components/forum/types'
import {
  fetchSearchProps,
  useSearchResults,
  type SearchState,
} from '@/hooks/forum/use-search-results'
import { useViewer } from '@/hooks/forum/use-viewer'
import { pluralize } from '@/utils/forum/format'
import { isPlainLeftClick } from '@/utils/forum/plain-click'
import { searchPath } from '@/utils/forum/urls'
import { EmptyState } from '../common/EmptyState'
import { LoadingSpinner } from '../common/LoadingSpinner'
import { CloseIcon, SearchIcon } from '../icons'
import theme from '../layout/ForumTheme.module.css'
import { AdvancedSearch } from './AdvancedSearch'
import { SearchResults } from './SearchResults'
import styles from './SearchFiltersModal.module.css'

type Choices = Pick<SearchIndexProps, 'categories' | 'tracks'>

interface SearchFiltersModalProps {
  // The text it opens with, which can have filters in it.
  initialText: string
  // Opens it with the text's results in place of the filters.
  showResults?: boolean
  onClose: () => void
}

/**
 * The search page's filters and results, over any forum page. The results take
 * the place of the filters, and "Change filters" brings those back. Render it
 * only while it is open.
 */
export function SearchFiltersModal({
  initialText,
  showResults = false,
  onClose,
}: SearchFiltersModalProps) {
  const [text, setText] = useState(initialText)
  const input = useRef<HTMLInputElement>(null)
  const version = usePage().version
  const signedIn = useViewer() !== null
  const choices = useFilterChoices(version)
  const { state, search, showMore, clear } = useSearchResults(version)

  useEffect(() => {
    if (showResults && initialText.trim()) {
      search(initialText.trim())
    }
    // Only when it opens.
    // eslint-disable-next-line react-hooks/exhaustive-deps
  }, [])

  const handleSubmit = (event: FormEvent<HTMLFormElement>) => {
    event.preventDefault()
    if (text.trim()) {
      search(text.trim())
    }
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
            {state ? 'Search results' : 'Search with filters'}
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
          <input
            id="search-filters-text"
            ref={input}
            type="search"
            className={styles.input}
            placeholder="Search threads and posts"
            autoComplete="off"
            autoFocus
            value={text}
            onChange={(event) => setText(event.target.value)}
          />
          {text !== '' && (
            <button
              type="button"
              className={styles.clear}
              title="Clear the search"
              aria-label="Clear the search"
              onClick={() => {
                setText('')
                clear()
                input.current?.focus()
              }}
            >
              <CloseIcon />
            </button>
          )}
        </div>
        {state ? (
          <Results state={state} onShowMore={showMore} onLeave={onClose} />
        ) : choices ? (
          <AdvancedSearch
            value={text}
            onChange={setText}
            categories={choices.categories}
            tracks={choices.tracks}
            signedIn={signedIn}
          />
        ) : (
          <LoadingSpinner label="Loading the filters" />
        )}
        <footer className={styles.footer}>
          {state ? (
            <button type="button" className="btn-default btn-s" onClick={clear}>
              Change filters
            </button>
          ) : (
            <button
              type="button"
              className="btn-default btn-s"
              onClick={() => setText('')}
            >
              Clear
            </button>
          )}
          <button
            type="submit"
            className="btn-primary btn-s"
            disabled={!text.trim()}
          >
            Search
          </button>
        </footer>
      </form>
    </Modal>
  )
}

function Results({
  state,
  onShowMore,
  onLeave,
}: {
  state: SearchState
  onShowMore: () => void
  onLeave: () => void
}) {
  const { q, results, totalCount, page, totalPages, loading } = state

  // A link in the results goes to its page, without the modal over it. This runs
  // before the link's own handler, which cancels the click.
  const handleClick = (event: MouseEvent<HTMLDivElement>) => {
    if (isPlainLeftClick(event) && (event.target as Element).closest('a')) {
      onLeave()
    }
  }

  return (
    <div className={styles.results} onClickCapture={handleClick}>
      {results.length > 0 && (
        <p role="status" className={styles.count}>
          {pluralize(totalCount, 'result')}
        </p>
      )}
      {results.length === 0 && !loading && (
        <EmptyState
          Icon={SearchIcon}
          title={`Nothing matched \u201c${q}\u201d`}
          text="Try fewer words or fewer filters."
        />
      )}
      {results.length > 0 && <SearchResults results={results} />}
      {loading && <LoadingSpinner label="Searching" />}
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

// The categories and tracks to choose from, which a thread page doesn't have. If
// they can't load, the browser goes to the search page.
function useFilterChoices(version: string | null): Choices | null {
  const [choices, setChoices] = useState<Choices | null>(null)

  useEffect(() => {
    let live = true
    fetchSearchProps(searchPath(), ['categories', 'tracks'], version)
      .then((props) => live && setChoices(props))
      .catch(() => live && window.location.assign(`${searchPath()}#filters`))
    return () => {
      live = false
    }
  }, [version])

  return choices
}
