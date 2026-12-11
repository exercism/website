import React, {
  useEffect,
  useRef,
  useState,
  type FormEvent,
  type KeyboardEvent,
} from 'react'
import { readField, takeFilters } from '@/utils/forum/search-query'
import { searchPath } from '@/utils/forum/urls'
import { useAppTranslation } from '@/i18n/useAppTranslation'
import { FilterFields } from './FilterFields'
import { SearchBox, type Search } from './SearchBox'
import { SearchModal } from './SearchModal'
import type { SearchScope } from '@/hooks/forum/use-search-scope'
import { CloseIcon } from '../icons'
import styles from './QuickSearch.module.css'

/**
 * The search in the forum's bar. Enter and the search button show the results in a
 * modal. In a category or a thread it starts with a "This category" bubble, and
 * removing that searches every thread. The filters icon opens fields that add and
 * remove bubbles.
 */
export function QuickSearch({
  scope = null,
  id = 'forum-search',
  initialQuery = '',
  onSearch,
}: {
  scope?: SearchScope | null
  // The box's id. The thread list has a second box on a phone.
  id?: string
  // The search page starts the box with its search.
  initialQuery?: string
  // In place of showing the results in a modal, as the search page does.
  onSearch?: (query: string) => void
}) {
  const { t } = useAppTranslation('components/forum/search/QuickSearch.tsx')
  const initial = takeFilters(initialQuery, true)
  const [text, setText] = useState(initial.text)
  // The filters that were typed or chosen.
  const [filters, setFilters] = useState<string[]>(initial.filters)
  const [removedCategory, setRemovedCategory] = useState<string | null>(null)
  // Another category takes the place of the one being read.
  const category =
    scope && scope.key !== removedCategory && !filters.some(isCategory)
      ? scope
      : null
  const bubbles = category ? [category.filter, ...filters] : filters
  const query = [...bubbles, text].join(' ').trim()
  const hasQuery = text.trim() !== '' || filters.length > 0
  // The fields for the filters, in a popover under the box.
  const [showFilters, setShowFilters] = useState(false)
  // The search whose results the modal shows.
  const [searched, setSearched] = useState<string | null>(null)
  const root = useRef<HTMLFormElement>(null)
  const popover = useRef<HTMLDivElement>(null)
  const filtersButton = useRef<HTMLButtonElement>(null)

  // A new search on the search page (Back and Forward, for example) fills the
  // box again.
  useEffect(() => {
    const next = takeFilters(initialQuery, true)
    setText(next.text)
    setFilters(next.filters)
  }, [initialQuery])

  // The filters modal sends people to the search page with #filters if it
  // can't load the filters, so they open there.
  useEffect(() => {
    if (onSearch && window.location.hash === '#filters') {
      setShowFilters(true)
    }
    // Only when the page first loads.
    // eslint-disable-next-line react-hooks/exhaustive-deps
  }, [])

  useEffect(() => {
    if (!showFilters) {
      return
    }
    const close = (event: MouseEvent) => {
      if (!root.current?.contains(event.target as Node)) {
        setShowFilters(false)
      }
    }
    document.addEventListener('mousedown', close)
    return () => document.removeEventListener('mousedown', close)
  }, [showFilters])

  // The category being read stays the page's own bubble.
  const change = (next: Search) => {
    if (scope) {
      const isKept = next.filters.includes(scope.filter)
      setRemovedCategory(isKept ? null : scope.key)
    }
    setFilters(next.filters.filter((filter) => filter !== scope?.filter))
    setText(next.text)
  }
  const changeQuery = (next: string) => change(takeFilters(next, true))

  // If the focus was in the filters, it goes back to the button that opened them.
  const handleKeyDown = (event: KeyboardEvent<HTMLFormElement>) => {
    if (event.key !== 'Escape' || !showFilters) {
      return
    }
    if (popover.current?.contains(document.activeElement)) {
      filtersButton.current?.focus()
    }
    setShowFilters(false)
  }

  const handleSubmit = (event: FormEvent<HTMLFormElement>) => {
    event.preventDefault()
    if (!hasQuery) {
      setShowFilters(true)
      return
    }
    // A filter at the end of the text is finished too.
    changeQuery(query)
    setShowFilters(false)
    if (onSearch) {
      onSearch(query)
    } else {
      setSearched(query)
    }
  }

  return (
    <>
      <form
        action={searchPath()}
        method="get"
        className={styles.search}
        role="search"
        ref={root}
        onSubmit={handleSubmit}
        onKeyDown={handleKeyDown}
      >
        <SearchBox
          id={id}
          label={t('label')}
          placeholder={t('placeholder')}
          thisCategory={scope?.filter}
          filters={bubbles}
          text={text}
          onChange={(next) => {
            change(next)
            setShowFilters(false)
          }}
          canClear={text !== '' || filters.length > 0}
          onClear={() => {
            setText('')
            setFilters([])
          }}
          showFilters={showFilters}
          onShowFilters={setShowFilters}
          filtersButtonRef={filtersButton}
        />
        {showFilters && (
          <div
            ref={popover}
            className={styles.popover}
            role="group"
            aria-label={t('filters')}
          >
            <header className={styles.popoverHead}>
              <h2 className={styles.popoverTitle}>{t('filters')}</h2>
              <button
                type="button"
                className={styles.closeFilters}
                aria-label={t('closeFilters')}
                onClick={() => {
                  setShowFilters(false)
                  filtersButton.current?.focus()
                }}
              >
                <CloseIcon />
              </button>
            </header>
            <div className={styles.fields}>
              <FilterFields value={query} onChange={changeQuery} />
            </div>
            <footer className={styles.footer}>
              <button
                type="button"
                className="btn-default btn-s"
                onClick={() => changeQuery('')}
              >
                {t('clear')}
              </button>
              <button
                type="submit"
                className="btn-primary btn-s"
                disabled={!hasQuery}
              >
                {t('search')}
              </button>
            </footer>
          </div>
        )}
      </form>
      {/* Outside the form, as it has a form of its own. */}
      {searched !== null && (
        <SearchModal
          initialText={searched}
          thisCategory={scope?.filter}
          onClose={() => setSearched(null)}
        />
      )}
    </>
  )
}

const isCategory = (filter: string) => readField(filter, 'category').length > 0
