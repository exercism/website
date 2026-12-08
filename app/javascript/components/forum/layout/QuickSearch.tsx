import React, {
  useEffect,
  useId,
  useRef,
  useState,
  type FormEvent,
  type KeyboardEvent,
} from 'react'
import { router } from '@inertiajs/react'
import type { QuickSearchResult } from '@/components/forum/types'
import { fetchQuickSearch } from '@/utils/forum/api'
import { jumpToPost } from '@/utils/forum/jump-to-post'
import { isPlainLeftClick } from '@/utils/forum/plain-click'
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
 * thread being read or its category. Choosing one keeps the search to it. The
 * thread being read, or the list's category, is already chosen. As someone types, it lists a
 * few matching threads (or posts, when searching in a thread), and after "#",
 * "@" or "track:" it offers the values that fit. Enter shows all the
 * results in a modal.
 */
export function QuickSearch({
  scopes = NO_SCOPES,
}: {
  scopes?: SearchScope[]
}) {
  const [text, setText] = useState('')
  const [scopeKey, setScopeKey] = useState<string | null>(null)
  // The first place is where the reader is: the thread, or the list's category. It
  // is searched until another is chosen. A place chosen on another page is
  // forgotten, as it isn't offered here.
  const all = scopes.find(({ kind }) => kind === 'all')
  const scope = scopes.find(({ key }) => key === scopeKey) ?? scopes[0]
  const inThread = scope?.kind === 'thread'
  // The text with the place's filter, for the server.
  const query =
    scope?.kind === 'category' || scope?.kind === 'track'
      ? `${scope.filter} ${text}`
      : text
  const [result, setResult] = useState<QuickSearchResult | null>(null)
  const [open, setOpen] = useState(false)
  // The modal, with the filters or with the results.
  const [modal, setModal] = useState<'filters' | 'results' | null>(null)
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
  // Threads are searched on the server, so there is no answer until it replies.
  const hasNoMatches =
    hasText &&
    (inThread
      ? postItems.length === 0
      : result !== null && resultItems.length === 0)
  // Where the search is kept to. It stays in the box while someone types.
  const prefix =
    scope?.kind === 'thread'
      ? 'this thread'
      : scope?.kind === 'category' || scope?.kind === 'track'
      ? scope.label
      : 'all threads'
  const showList = open && (hasText || scopes.length > 0)

  const choose = (item: Item) => {
    if (item.kind === 'scope') {
      // Choosing the chosen place goes back to the whole forum.
      setScopeKey((item.scope === scope && all ? all : item.scope).key)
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
    setModal(hasText ? 'results' : 'filters')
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
        <div className={styles.box}>
          <SearchIcon className={styles.searchIcon} />
          <label htmlFor="forum-search" aria-hidden="true">
            <span>Search in {prefix}</span>:
          </label>

          <input
            id="forum-search"
            name="q"
            type="search"
            placeholder={placeholderFor(scope)}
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
                setModal('filters')
              }}
            >
              <SlidersIcon />
            </button>
          </div>
        </div>
        {showList && (
          <div className={styles.dropdown}>
            {hasNoMatches && (
              <p role="status" className={styles.none}>
                {inThread
                  ? 'No posts on this page match.'
                  : 'No threads match.'}
              </p>
            )}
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
            {hasText && (
              <a
                href={searchPath({ q: query.trim() })}
                className={styles.all}
                onClick={(event) => {
                  if (isPlainLeftClick(event)) {
                    event.preventDefault()
                    setOpen(false)
                    setModal('results')
                  }
                }}
              >
                {inThread
                  ? 'Search all threads'
                  : 'See all results, with filters'}
              </a>
            )}
          </div>
        )}
      </form>
      {/* Outside the form, as it has a form of its own. */}
      {modal && (
        <SearchFiltersModal
          initialText={inThread ? text : query.trim()}
          showResults={modal === 'results'}
          onClose={() => setModal(null)}
        />
      )}
    </>
  )
}

// Only a phone shows it, as there is no room for the prefix.
function placeholderFor(scope?: SearchScope): string {
  switch (scope?.kind) {
    case 'thread':
      return 'Search in this thread'
    case 'category':
    case 'track':
      return `Search in ${scope.label}`
    default:
      return 'Search all threads'
  }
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
      {(scope.kind === 'thread' || scope.kind === 'all') && (
        <MessagesIcon className={styles.scopeIcon} />
      )}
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
