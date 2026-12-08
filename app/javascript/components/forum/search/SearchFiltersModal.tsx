import React, { useEffect, useState, type FormEvent } from 'react'
import { router, usePage } from '@inertiajs/react'
import { Modal } from '@/components/modals/Modal'
import type { SearchIndexProps } from '@/components/forum/types'
import { useViewer } from '@/hooks/forum/use-viewer'
import { searchPath } from '@/utils/forum/urls'
import { LoadingSpinner } from '../common/LoadingSpinner'
import { CloseIcon } from '../icons'
import theme from '../layout/ForumTheme.module.css'
import { AdvancedSearch } from './AdvancedSearch'
import styles from './SearchFiltersModal.module.css'

type Choices = Pick<SearchIndexProps, 'categories' | 'tracks'>

interface SearchFiltersModalProps {
  // The text it opens with, which can have filters in it.
  initialText: string
  onClose: () => void
}

/**
 * The search page's filters, over any forum page. Searching goes to the search
 * page's results. Render it only while it is open.
 */
export function SearchFiltersModal({
  initialText,
  onClose,
}: SearchFiltersModalProps) {
  const [text, setText] = useState(initialText)
  const signedIn = useViewer() !== null
  const choices = useFilterChoices()

  const handleSubmit = (event: FormEvent<HTMLFormElement>) => {
    event.preventDefault()
    onClose()
    router.visit(searchPath({ q: text.trim() }))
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
            Search with filters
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
        <input
          id="search-filters-text"
          type="search"
          className={styles.input}
          placeholder="Search threads and posts"
          autoComplete="off"
          autoFocus
          value={text}
          onChange={(event) => setText(event.target.value)}
        />
        {choices ? (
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
          <button
            type="button"
            className="btn-default btn-s"
            onClick={() => setText('')}
          >
            Clear
          </button>
          <button type="submit" className="btn-primary btn-s">
            Search
          </button>
        </footer>
      </form>
    </Modal>
  )
}

// The categories and tracks to choose from. A thread page doesn't have them, so
// this asks the search page for its props, as an Inertia partial reload does.
// If that fails, the browser goes to the search page.
function useFilterChoices(): Choices | null {
  const { version } = usePage()
  const [choices, setChoices] = useState<Choices | null>(null)

  useEffect(() => {
    let live = true
    fetch(searchPath(), {
      headers: {
        Accept: 'application/json',
        'X-Requested-With': 'XMLHttpRequest',
        'X-Inertia': 'true',
        'X-Inertia-Version': version ?? '',
        'X-Inertia-Partial-Component': 'Forum/Search/Index',
        'X-Inertia-Partial-Data': 'categories,tracks',
      },
    })
      .then((response) => {
        if (!response.ok) {
          throw new Error(`The filters failed to load: ${response.status}`)
        }
        return response.json()
      })
      .then((page: { props: Choices }) => live && setChoices(page.props))
      .catch(() => live && window.location.assign(`${searchPath()}#filters`))
    return () => {
      live = false
    }
  }, [version])

  return choices
}
