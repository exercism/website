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
import { replaceLastWord } from '@/utils/forum/search-query'
import { searchPath } from '@/utils/forum/urls'
import { SearchIcon } from '../icons'
import styles from './QuickSearch.module.css'

const DEBOUNCE_MS = 250

type Item =
  | { kind: 'thread'; key: string; label: string; detail: string; path: string }
  | { kind: 'suggestion'; key: string; label: string; insert: string }

// The thread list's search box. As someone types it lists a few matching
// threads, and after "#", "@" or "track:" it offers the values that fit. Enter
// opens the full search, with all of the filters it understands.
export function QuickSearch() {
  const [text, setText] = useState('')
  const [result, setResult] = useState<QuickSearchResult | null>(null)
  const [open, setOpen] = useState(false)
  const [active, setActive] = useState(-1)
  const listId = useId()
  const root = useRef<HTMLFormElement>(null)
  const input = useRef<HTMLInputElement>(null)
  // Only the latest request may set the result, as replies can arrive late.
  const latest = useRef(0)

  useEffect(() => {
    const trimmed = text.trim()
    // One letter finds too much. A lone # or @ starts a list of values.
    if (trimmed.length < 2 && !/^[#@]/.test(trimmed)) {
      latest.current += 1
      setResult(null)
      return
    }
    const request = ++latest.current
    const timer = setTimeout(() => {
      fetchQuickSearch(text)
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
  }, [text])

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

  const items: Item[] = result
    ? [
        ...result.suggestions.map((s) => ({
          kind: 'suggestion' as const,
          key: s.insert,
          label: s.label,
          insert: s.insert,
        })),
        ...result.threads.map((t) => ({
          kind: 'thread' as const,
          key: `thread-${t.id}`,
          label: t.title,
          detail: t.isResolved ? `${t.category}, solved` : t.category,
          path: t.path,
        })),
      ]
    : []
  const showList = open && text.trim() !== ''

  const choose = (item: Item) => {
    if (item.kind === 'suggestion') {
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
    setOpen(false)
    router.visit(searchPath({ q: text.trim() }))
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
        placeholder="Search the forum"
        autoComplete="off"
        role="combobox"
        aria-expanded={showList}
        aria-controls={listId}
        aria-autocomplete="list"
        aria-activedescendant={active >= 0 ? `${listId}-${active}` : undefined}
        ref={input}
        value={text}
        onChange={(event) => {
          setText(event.target.value)
          setOpen(true)
        }}
        onFocus={() => setOpen(true)}
        onKeyDown={handleKeyDown}
      />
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
                <span className={styles.label}>{item.label}</span>
                {item.kind === 'thread' && (
                  <span className={styles.detail}>{item.detail}</span>
                )}
              </li>
            ))}
          </ul>
          <Link
            href={searchPath({ q: text.trim() })}
            className={styles.all}
            onClick={() => setOpen(false)}
          >
            See all results, with filters
          </Link>
        </div>
      )}
    </form>
  )
}
