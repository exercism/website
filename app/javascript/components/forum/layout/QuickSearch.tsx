import React, {
  useEffect,
  useId,
  useRef,
  useState,
  type FormEvent,
  type KeyboardEvent,
} from 'react'
import { Link, router } from '@inertiajs/react'
import type { QuickSearchResult } from '@/components/forum/types'
import { fetchQuickSearch } from '@/utils/forum/api'
import { jumpToPost } from '@/utils/forum/jump-to-post'
import { searchPosts } from '@/utils/forum/search-posts'
import { replaceLastWord } from '@/utils/forum/search-query'
import { searchPath } from '@/utils/forum/urls'
import {
  CheckIcon,
  CloseIcon,
  MessagesIcon,
  SearchIcon,
  SlidersIcon,
} from '../icons'
import { SearchFiltersModal } from '../search/SearchFiltersModal'
import type { SearchScope } from './use-search-scopes'
import styles from './QuickSearch.module.css'

const DEBOUNCE_MS = 250
const NO_SCOPES: SearchScope[] = []

type Item =
  | { kind: 'thread'; key: string; label: string; detail: string; path: string }
  | { kind: 'suggestion'; key: string; label: string; insert: string }
  | { kind: 'post'; key: string; label: string; detail: string; number: number }
  | { kind: 'scope'; key: string; label: string; scope: SearchScope }

/**
 * The forum's search box. Clicking it offers places to search in, such as the
 * thread being read or its category. Choosing one keeps the search to it, and
 * choosing it again goes back to the whole forum. As someone types, it lists a
 * few matching threads (or posts, when searching in a thread), and after "#",
 * "@" or "track:" it offers the values that fit. Enter opens the full search,
 * with all of the filters it understands.
 */
export function QuickSearch({
  scopes = NO_SCOPES,
}: {
  scopes?: SearchScope[]
}) {
  const [text, setText] = useState('')
  const [scopeKey, setScopeKey] = useState<string | null>(null)
  // A place chosen on another page is forgotten, as it isn't offered here.
  const scope = scopes.find(({ key }) => key === scopeKey)
  const inThread = scope?.kind === 'thread'
  // The text with the place's filter, for the server.
  const query =
    scope && scope.kind !== 'thread' ? `${scope.filter} ${text}` : text
  const [result, setResult] = useState<QuickSearchResult | null>(null)
  const [open, setOpen] = useState(false)
  const [showFilters, setShowFilters] = useState(false)
  const [active, setActive] = useState(-1)
  const listId = useId()
  const root = useRef<HTMLFormElement>(null)
  const input = useRef<HTMLInputElement>(null)
  // Only the latest request may set the result, as replies can arrive late.
  const latest = useRef(0)

  useEffect(() => {
    const trimmed = text.trim()
    // One letter finds too much. A lone # or @ starts a list of values.
    // A thread's posts are searched here in the browser.
    if (inThread || (trimmed.length < 2 && !/^[#@]/.test(trimmed))) {
      latest.current += 1
      setResult(null)
      return
    }
    const request = ++latest.current
    const timer = setTimeout(() => {
      fetchQuickSearch(query)
        .then((fetched) => {
          if (request === latest.current) {
            setResult(fetched)
            setActive(-1)
          }
        })
        .catch(() => {
          if (request === latest.current) {
            setResult(null)
          }
        })
    }, DEBOUNCE_MS)
    return () => clearTimeout(timer)
  }, [text, query, inThread])

  useEffect(() => {
    if (!open) {
      return
    }
    const close = (event: MouseEvent) => {
      if (!root.current?.contains(event.target as Node)) {
        setOpen(false)
      }
    }
    document.addEventListener('mousedown', close)
    return () => document.removeEventListener('mousedown', close)
  }, [open])

  const scopeItems: Item[] = scopes.map((s) => ({
    kind: 'scope',
    key: s.key,
    label: s.label,
    scope: s,
  }))
  const postItems: Item[] =
    scope?.kind === 'thread'
      ? searchPosts(scope.posts, text).map((match) => ({
          kind: 'post',
          key: `post-${match.number}`,
          label: match.excerpt,
          detail: `${match.handle}, post ${match.number}`,
          number: match.number,
        }))
      : []
  const resultItems: Item[] = result
    ? [
        ...result.suggestions.map((s) => ({
          kind: 'suggestion' as const,
          key: s.insert,
          label: s.label,
          insert: s.insert,
        })),
        ...result.threads.map((t) => ({
          kind: 'thread' as const,
          key: `thread-result-${t.id}`,
          label: t.title,
          detail: t.isResolved ? `${t.category}, solved` : t.category,
          path: t.path,
        })),
      ]
    : []
  const items = [...scopeItems, ...postItems, ...resultItems]
  const hasText = text.trim() !== ''
  const showList = open && (hasText || scopes.length > 0)

  const choose = (item: Item) => {
    if (item.kind === 'scope') {
      setScopeKey(item.scope.key === scopeKey ? null : item.scope.key)
      setActive(-1)
      input.current?.focus()
    } else if (item.kind === 'post') {
      setOpen(false)
      jumpToPost(item.number)
    } else if (item.kind === 'suggestion') {
      setText(replaceLastWord(text, item.insert))
      input.current?.focus()
    } else {
      setOpen(false)
      router.visit(item.path)
    }
  }

  const handleSubmit = (event: FormEvent<HTMLFormElement>) => {
    event.preventDefault()
    if (active >= 0 && items[active]) {
      choose(items[active])
      return
    }
    if (inThread) {
      if (postItems[0]) {
        choose(postItems[0])
      }
      return
    }
    setOpen(false)
    router.visit(searchPath({ q: query.trim() }))
  }

  const handleKeyDown = (event: KeyboardEvent<HTMLInputElement>) => {
    if (event.key === 'Escape') {
      setOpen(false)
    } else if (event.key === 'ArrowDown' && items.length > 0) {
      event.preventDefault()
      setOpen(true)
      setActive((active + 1) % items.length)
    } else if (event.key === 'ArrowUp' && items.length > 0) {
      event.preventDefault()
      setActive((active - 1 + items.length) % items.length)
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
        <SearchIcon className={styles.searchIcon} />
        <input
          id="forum-search"
          name="q"
          type="search"
          placeholder={scope ? `Search in ${scope.label}` : 'Search the forum'}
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
          onChange={(event) => {
            setText(event.target.value)
            setActive(-1)
            setOpen(true)
          }}
          onFocus={() => setOpen(true)}
          onClick={() => setOpen(true)}
          onKeyDown={handleKeyDown}
        />
        <div className={styles.buttons}>
          {text !== '' && (
            <button
              type="button"
              title="Clear the search"
              aria-label="Clear the search"
              onClick={() => {
                setText('')
                setActive(-1)
                input.current?.focus()
              }}
            >
              <CloseIcon />
            </button>
          )}
          <button
            type="button"
            title="Search with filters"
            aria-label="Search with filters"
            aria-haspopup="dialog"
            onClick={() => {
              setOpen(false)
              setShowFilters(true)
            }}
          >
            <SlidersIcon />
          </button>
        </div>
        {showList && (
          <div className={styles.dropdown}>
            <ul id={listId} role="listbox" className={styles.list}>
              {items.map((item, index) => (
                <li
                  key={item.key}
                  id={`${listId}-${index}`}
                  role="option"
                  aria-selected={index === active}
                  className={index === active ? styles.active : undefined}
                  onMouseDown={(event) => event.preventDefault()}
                  onClick={() => choose(item)}
                >
                  {item.kind === 'scope' ? (
                    <ScopeLabel
                      scope={item.scope}
                      isChosen={item.scope === scope}
                    />
                  ) : (
                    <span className={styles.label}>{item.label}</span>
                  )}
                  {(item.kind === 'thread' || item.kind === 'post') && (
                    <span className={styles.detail}>{item.detail}</span>
                  )}
                </li>
              ))}
            </ul>
            {inThread && hasText && postItems.length === 0 && (
              <p className={styles.none}>No posts on this page match.</p>
            )}
            {!inThread && hasText && (
              <Link
                href={searchPath({ q: query.trim() })}
                className={styles.all}
                onClick={() => setOpen(false)}
              >
                See all results, with filters
              </Link>
            )}
          </div>
        )}
      </form>
      {/* Outside the form, as it has a form of its own. */}
      {showFilters && (
        <SearchFiltersModal
          initialText={inThread ? text : query.trim()}
          onClose={() => setShowFilters(false)}
        />
      )}
    </>
  )
}

// "in ■ Programming", with a tick when the search is kept to it.
function ScopeLabel({
  scope,
  isChosen,
}: {
  scope: SearchScope
  isChosen: boolean
}) {
  return (
    <span className={`${styles.scope} ${isChosen ? styles.chosen : ''}`}>
      <SearchIcon className={styles.scopeIcon} />
      <span className={styles.in}>in</span>
      {scope.kind === 'thread' && <MessagesIcon className={styles.scopeIcon} />}
      {scope.kind === 'category' && (
        <span className={`${styles.square} ${scope.toneClass}`} />
      )}
      {scope.kind === 'track' && (
        <img src={scope.iconUrl} alt="" className={styles.trackIcon} />
      )}
      <span className={styles.label}>{scope.label}</span>
      {isChosen && <CheckIcon className={styles.tick} />}
    </span>
  )
}
