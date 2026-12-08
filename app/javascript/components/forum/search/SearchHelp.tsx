import React, { useEffect, useId, useRef, useState } from 'react'
import styles from './SearchHelp.module.css'

const FILTERS: [string, string][] = [
  ['@alice or user:alice', 'Posts by a user'],
  ['started:@alice', 'Threads that a user started'],
  ['#ruby or #parent:sub', 'A category, or a subcategory under its parent'],
  ['track:ruby or track:general', 'A track, or threads about no track'],
  ['exercise:two-fer', 'An exercise'],
  ['status:open, closed, resolved, unresolved or noreplies', 'Thread status'],
  ['in:pinned', 'Pinned threads'],
  ['in:title, in:first or in:replies', 'Only titles, opening posts or replies'],
  ['with:images', 'Posts with images'],
  ['min_posts:3, max_posts:10, min_views:100, max_views:500', 'Counts'],
  [
    'after:2026-12, before:2026-12-25 or after:7',
    'A year, a month, a day or a number of days ago. after: starts at the beginning of that period, and before: stops there.',
  ],
  [
    'in:likes, in:posted, in:started, in:watching or in:unseen',
    'Your own posts and threads (signed in)',
  ],
  ['order:latest, oldest, likes, views or relevance', 'The order of results'],
]

// A button with a list of the filters that the search box understands.
export function SearchHelp() {
  const [open, setOpen] = useState(false)
  const id = useId()
  const root = useRef<HTMLDivElement>(null)
  const button = useRef<HTMLButtonElement>(null)

  useEffect(() => {
    if (!open) {
      return
    }
    const close = (event: MouseEvent | KeyboardEvent) => {
      if (event instanceof KeyboardEvent) {
        if (event.key === 'Escape') {
          setOpen(false)
          button.current?.focus()
        }
      } else if (!root.current?.contains(event.target as Node)) {
        setOpen(false)
      }
    }
    document.addEventListener('mousedown', close)
    document.addEventListener('keydown', close)
    return () => {
      document.removeEventListener('mousedown', close)
      document.removeEventListener('keydown', close)
    }
  }, [open])

  return (
    <div className={styles.root} ref={root}>
      <button
        ref={button}
        type="button"
        className={styles.button}
        aria-expanded={open}
        aria-controls={id}
        onClick={() => setOpen(!open)}
      >
        Search tips
      </button>
      {open && (
        <div
          id={id}
          role="region"
          aria-label="Search tips"
          className={styles.popover}
        >
          <p className={styles.intro}>
            Put these in the search box, with or without words. Use
            &ldquo;quotes&rdquo; for a phrase, <code>or</code> for either word
            and <code>-word</code> to leave one out.
          </p>
          <dl className={styles.list}>
            {FILTERS.map(([filter, meaning]) => (
              <div key={filter} className={styles.item}>
                <dt>
                  <code>{filter}</code>
                </dt>
                <dd>{meaning}</dd>
              </div>
            ))}
          </dl>
        </div>
      )}
    </div>
  )
}
