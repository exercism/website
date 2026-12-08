import React, {
  useEffect,
  useId,
  useRef,
  useState,
  type KeyboardEvent,
  type Ref,
} from 'react'
import type { QuickSearchResult } from '@/components/forum/types'
import { fetchQuickSearch } from '@/utils/forum/api'
import { takeFilters } from '@/utils/forum/search-query'
import { ChevronRightIcon, CloseIcon, SearchIcon, SlidersIcon } from '../icons'
import { SearchBubbles } from './SearchBubbles'
import styles from './SearchBox.module.css'

const DEBOUNCE_MS = 250
// The end of the text, when it starts a filter that has values to offer.
const STARTED_FILTER = /(?:^|\s)(#[\w:-]*|@[\w.-]*|tracks?:[\w+#.-]*)$/i

type Suggestion = QuickSearchResult['suggestions'][number]

export interface Search {
  // Such as "@iHiD". They are bubbles before the text.
  filters: string[]
  text: string
}

interface SearchBoxProps extends Search {
  id: string
  label: string
  // Shown while there are no filters.
  placeholder: string
  // The filter of the category being read, which says "This category".
  thisCategory?: string
  autoFocus?: boolean
  onChange: (search: Search) => void
  canClear: boolean
  onClear: () => void
  // The filters' fields, which the parent shows.
  showFilters: boolean
  onShowFilters: (show: boolean) => void
  // The button that shows the filters, so the parent can focus it again.
  filtersButtonRef?: Ref<HTMLButtonElement>
  // Slides a bar along the bottom of the box.
  searching?: boolean
}

/**
 * The search box in the forum's bar and in the search modal. It goes in a form,
 * which Enter and the search button submit. A filter typed in the box, such as
 * "@iHiD", becomes a bubble at the next space. After "#", "@" or "track:", it
 * offers the values that fit. Backspace at the start of the text removes the last
 * bubble.
 */
export function SearchBox({
  id,
  label,
  placeholder,
  thisCategory,
  autoFocus,
  filters,
  text,
  onChange,
  canClear,
  onClear,
  showFilters,
  onShowFilters,
  filtersButtonRef,
  searching = false,
}: SearchBoxProps) {
  const startedFilter = STARTED_FILTER.exec(text)?.[1]
  const [suggestions, setSuggestions] = useState<Suggestion[]>([])
  const [open, setOpen] = useState(false)
  const [active, setActive] = useState(-1)
  const listId = useId()
  const input = useRef<HTMLInputElement>(null)
  const showList = open && suggestions.length > 0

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

  const add = (added: string[], nextText: string) =>
    onChange({ filters: [...new Set([...filters, ...added])], text: nextText })

  const changeText = (next: string) => {
    const taken = takeFilters(next)
    add(taken.filters, taken.text)
    setActive(-1)
    setOpen(true)
  }

  const remove = (bubble: string) => {
    onChange({ filters: filters.filter((filter) => filter !== bubble), text })
    input.current?.focus()
  }

  // The suggestion's bubble takes the place of the word being typed.
  const choose = ({ insert }: Suggestion) => {
    add([insert], text.replace(/\S*$/, ''))
    setActive(-1)
    input.current?.focus()
  }

  const handleKeyDown = (event: KeyboardEvent<HTMLInputElement>) => {
    const { selectionStart, selectionEnd } = event.currentTarget
    if (event.key === 'Enter') {
      // It submits the form, unless a suggestion is chosen.
      setOpen(false)
      if (showList && suggestions[active]) {
        event.preventDefault()
        choose(suggestions[active])
      }
    } else if (event.key === 'Escape' && showList) {
      // Closes the list, and not the modal around it.
      event.stopPropagation()
      setOpen(false)
    } else if (event.key === 'ArrowDown' && showList) {
      event.preventDefault()
      setActive((active + 1) % suggestions.length)
    } else if (event.key === 'ArrowUp' && showList) {
      event.preventDefault()
      setActive(
        (Math.max(active, 0) - 1 + suggestions.length) % suggestions.length
      )
    } else if (
      event.key === 'Backspace' &&
      selectionStart === 0 &&
      selectionEnd === 0 &&
      filters.length > 0
    ) {
      event.preventDefault()
      remove(filters[filters.length - 1])
    }
  }

  return (
    <div className={styles.root}>
      <label htmlFor={id} className="sr-only">
        {label}
      </label>
      <div className={styles.box}>
        <SearchIcon className={styles.icon} />
        <SearchBubbles
          filters={filters}
          thisCategory={thisCategory}
          onRemove={remove}
        />
        <input
          id={id}
          name="q"
          type="search"
          placeholder={filters.length > 0 ? 'Search' : placeholder}
          autoComplete="off"
          autoFocus={autoFocus}
          role="combobox"
          aria-expanded={showList}
          aria-controls={listId}
          aria-autocomplete="list"
          aria-activedescendant={
            showList && active >= 0 ? `${listId}-${active}` : undefined
          }
          ref={input}
          value={text}
          onChange={(event) => changeText(event.target.value)}
          onFocus={() => setOpen(true)}
          onBlur={() => setOpen(false)}
          onKeyDown={handleKeyDown}
        />
        <div className={styles.buttons}>
          {canClear && (
            <button
              type="button"
              title="Clear the search"
              aria-label="Clear the search"
              onClick={() => {
                onClear()
                input.current?.focus()
              }}
            >
              <CloseIcon />
            </button>
          )}
          <button
            ref={filtersButtonRef}
            type="button"
            title="Filters"
            aria-label="Filters"
            aria-expanded={showFilters}
            onClick={() => onShowFilters(!showFilters)}
          >
            <SlidersIcon />
          </button>
          <button
            type="submit"
            // Purple once there is something to search for.
            className={`${styles.submit} ${canClear ? styles.ready : ''}`}
            title="Search"
            aria-label="Search"
          >
            <ChevronRightIcon />
          </button>
        </div>
        <span className={styles.track} aria-hidden="true">
          <span
            className={`${styles.progress} ${
              searching ? styles.searching : ''
            }`}
          />
        </span>
      </div>
      {showList && (
        <ul id={listId} role="listbox" className={styles.dropdown}>
          {suggestions.map((suggestion, index) => (
            <li
              key={suggestion.insert}
              id={`${listId}-${index}`}
              role="option"
              aria-selected={index === active}
              className={index === active ? styles.active : undefined}
              // Keeps the focus in the box.
              onMouseDown={(event) => event.preventDefault()}
              onClick={() => choose(suggestion)}
            >
              {suggestion.label}
            </li>
          ))}
        </ul>
      )}
    </div>
  )
}
