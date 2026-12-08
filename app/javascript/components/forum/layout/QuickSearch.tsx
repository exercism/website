import React, {
  useEffect,
  useId,
  useRef,
  useState,
  type FormEvent,
  type KeyboardEvent,
} from 'react'
import type { QuickSearchResult } from '@/components/forum/types'
import { fetchQuickSearch } from '@/utils/forum/api'
import { readField, takeFilters } from '@/utils/forum/search-query'
import { searchPath } from '@/utils/forum/urls'
import { CloseIcon, SearchIcon, SlidersIcon } from '../icons'
import { removesBubble, SearchBubbles } from '../search/SearchBubbles'
import { FilterFields } from '../search/FilterFields'
import { SearchFiltersModal } from '../search/SearchFiltersModal'
import type { SearchScope } from './use-search-scope'
import styles from './QuickSearch.module.css'

const DEBOUNCE_MS = 250
// The end of the text, when it starts a filter that has values to offer.
const STARTED_FILTER = /(?:^|\s)(#[\w:-]*|@[\w.-]*|tracks?:[\w+#.-]*)$/i

type Suggestion = QuickSearchResult['suggestions'][number]

/**
 * The forum's search box. Enter and the search icon show the results in a modal.
 * The filters are bubbles before the text. In a category or a thread it starts
 * with "This category", and removing that searches every thread. A filter typed
 * in the box, such as "@iHiD", becomes a bubble at the next space. After "#", "@"
 * or "track:", it offers the values that fit. The filters icon opens fields that
 * add and remove bubbles.
 */
export function QuickSearch({ scope = null }: { scope?: SearchScope | null }) {
  const [text, setText] = useState('')
  // The filters that were typed or chosen.
  const [filters, setFilters] = useState<string[]>([])
  const [removedCategory, setRemovedCategory] = useState<string | null>(null)
  // Another category takes the place of the one being read.
  const category =
    scope && scope.key !== removedCategory && !filters.some(isCategory)
      ? scope
      : null
  const bubbles = category ? [category.filter, ...filters] : filters
  const query = [...bubbles, text].join(' ').trim()
  const hasQuery = text.trim() !== '' || filters.length > 0
  const startedFilter = STARTED_FILTER.exec(text)?.[1]
  const [suggestions, setSuggestions] = useState<Suggestion[]>([])
  const [open, setOpen] = useState(false)
  // The fields for the filters, in a popover under the box.
  const [showFilters, setShowFilters] = useState(false)
  // The search whose results the modal shows.
  const [searched, setSearched] = useState<string | null>(null)
  const [active, setActive] = useState(-1)
  const listId = useId()
  const root = useRef<HTMLFormElement>(null)
  const input = useRef<HTMLInputElement>(null)

  useEffect(() => {
    if (!startedFilter) {
      setSuggestions([])
      return
    }
    // A reply that arrives after more typing is ignored.
    let live = true
    const show = (found: Suggestion[]) => {
      if (live) {
        setSuggestions(found)
        setActive(-1)
      }
    }
    const timer = setTimeout(() => {
      fetchQuickSearch(startedFilter)
        .then((result) => show(result.suggestions))
        .catch(() => show([]))
    }, DEBOUNCE_MS)
    return () => {
      live = false
      clearTimeout(timer)
    }
  }, [startedFilter])

  useEffect(() => {
    if (!open && !showFilters) {
      return
    }
    const close = (event: MouseEvent) => {
      if (!root.current?.contains(event.target as Node)) {
        setOpen(false)
        setShowFilters(false)
      }
    }
    document.addEventListener('mousedown', close)
    return () => document.removeEventListener('mousedown', close)
  }, [open, showFilters])

  const showList = open && !showFilters && suggestions.length > 0

  const addFilters = (added: string[]) =>
    setFilters((current) => [...new Set([...current, ...added])])

  const changeText = (next: string) => {
    const taken = takeFilters(next)
    addFilters(taken.filters)
    setText(taken.text)
    setActive(-1)
    setOpen(true)
    setShowFilters(false)
  }

  // The fields give back the whole search. The category being read stays the
  // page's own bubble.
  const changeQuery = (next: string) => {
    const taken = takeFilters(next, true)
    if (scope) {
      const isKept = taken.filters.includes(scope.filter)
      setRemovedCategory(isKept ? null : scope.key)
    }
    setFilters(taken.filters.filter((filter) => filter !== scope?.filter))
    setText(taken.text)
  }

  const removeBubble = (bubble: string) => {
    if (bubble === category?.filter) {
      setRemovedCategory(category.key)
    } else {
      setFilters((current) => current.filter((filter) => filter !== bubble))
    }
    setActive(-1)
    input.current?.focus()
  }

  // The suggestion's bubble takes the place of the word being typed.
  const choose = ({ insert }: Suggestion) => {
    setActive(-1)
    addFilters([insert])
    setText(text.replace(/\S*$/, ''))
    input.current?.focus()
  }

  const showResults = () => {
    setOpen(false)
    if (!hasQuery) {
      setShowFilters(true)
      return
    }
    // A filter at the end of the text is finished too.
    const taken = takeFilters(text, true)
    addFilters(taken.filters)
    setText(taken.text)
    setShowFilters(false)
    setSearched(query)
  }

  const handleSubmit = (event: FormEvent<HTMLFormElement>) => {
    event.preventDefault()
    if (showList && suggestions[active]) {
      choose(suggestions[active])
    } else {
      showResults()
    }
  }

  const handleKeyDown = (event: KeyboardEvent<HTMLInputElement>) => {
    if (event.key === 'Escape') {
      setOpen(false)
      setShowFilters(false)
    } else if (event.key === 'ArrowDown' && showList) {
      event.preventDefault()
      setActive((active + 1) % suggestions.length)
    } else if (event.key === 'ArrowUp' && showList) {
      event.preventDefault()
      setActive(
        (Math.max(active, 0) - 1 + suggestions.length) % suggestions.length
      )
    } else if (removesBubble(event) && bubbles.length > 0) {
      event.preventDefault()
      removeBubble(bubbles[bubbles.length - 1])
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
      >
        <label htmlFor="forum-search" className="sr-only">
          Search the forum
        </label>
        <div className={styles.box}>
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
            filters={bubbles}
            thisCategory={scope?.filter}
            onRemove={removeBubble}
          />
          <input
            id="forum-search"
            name="q"
            type="search"
            placeholder={bubbles.length > 0 ? 'Search' : 'Search all threads'}
            autoComplete="off"
            role="combobox"
            aria-expanded={showList}
            aria-controls={listId}
            aria-autocomplete="list"
            aria-activedescendant={
              active >= 0 ? `${listId}-${active}` : undefined
            }
            ref={input}
            value={text}
            onChange={(event) => changeText(event.target.value)}
            onFocus={() => setOpen(true)}
            onClick={() => setOpen(true)}
            onKeyDown={handleKeyDown}
          />
          <div className={styles.buttons}>
            {(text !== '' || filters.length > 0) && (
              <button
                type="button"
                title="Clear the search"
                aria-label="Clear the search"
                onClick={() => {
                  setText('')
                  setFilters([])
                  setActive(-1)
                  input.current?.focus()
                }}
              >
                <CloseIcon />
              </button>
            )}
            <button
              type="button"
              title="Filters"
              aria-label="Filters"
              aria-expanded={showFilters}
              onClick={() => {
                setOpen(false)
                setShowFilters(!showFilters)
              }}
            >
              <SlidersIcon />
            </button>
          </div>
        </div>
        {showList && (
          <ul id={listId} role="listbox" className={styles.dropdown}>
            {suggestions.map(({ insert, label }, index) => (
              <li
                key={insert}
                id={`${listId}-${index}`}
                role="option"
                aria-selected={index === active}
                className={index === active ? styles.active : undefined}
                onMouseDown={(event) => event.preventDefault()}
                onClick={() => choose({ insert, label } as Suggestion)}
              >
                {label}
              </li>
            ))}
          </ul>
        )}
        {showFilters && (
          <div className={styles.popover} role="group" aria-label="Filters">
            <div className={styles.fields}>
              <FilterFields value={query} onChange={changeQuery} />
            </div>
            <footer className={styles.footer}>
              <button
                type="button"
                className="btn-default btn-s"
                onClick={() => changeQuery('')}
              >
                Clear
              </button>
              <button
                type="submit"
                className="btn-primary btn-s"
                disabled={!hasQuery}
              >
                Search
              </button>
            </footer>
          </div>
        )}
      </form>
      {/* Outside the form, as it has a form of its own. */}
      {searched !== null && (
        <SearchFiltersModal
          initialText={searched}
          thisCategory={scope?.filter}
          onClose={() => setSearched(null)}
        />
      )}
    </>
  )
}

const isCategory = (filter: string) => readField(filter, 'category').length > 0
