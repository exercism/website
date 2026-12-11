import React, { useEffect, useId, useRef, useState } from 'react'
import { Trans } from 'react-i18next'
import { useAppTranslation } from '@/i18n/useAppTranslation'
import styles from './SearchHelp.module.css'

// Each filter's syntax, in the words of the search box, which stay in English.
// The key names its meaning, under "meanings", and "or" joins the examples
// in the reader's language.
const FILTERS: { key: string; examples: string[] }[] = [
  { key: 'user', examples: ['@alice', 'user:alice'] },
  { key: 'started', examples: ['started:@alice'] },
  { key: 'category', examples: ['#ruby', '#parent:sub'] },
  { key: 'track', examples: ['track:ruby', 'track:general'] },
  { key: 'exercise', examples: ['exercise:two-fer'] },
  { key: 'locale', examples: ['locale:pt-BR'] },
  {
    key: 'status',
    examples: ['status:open', 'locked', 'resolved', 'unresolved', 'noreplies'],
  },
  { key: 'pinned', examples: ['in:pinned'] },
  { key: 'where', examples: ['in:title', 'in:first', 'in:replies'] },
  { key: 'images', examples: ['with:images'] },
  {
    key: 'counts',
    examples: ['min_posts:3, max_posts:10, min_views:100, max_views:500'],
  },
  {
    key: 'dates',
    examples: ['after:2026-12', 'before:2026-12-25', 'after:7'],
  },
  {
    key: 'yours',
    examples: [
      'in:likes',
      'in:posted',
      'in:started',
      'in:watching',
      'in:unseen',
    ],
  },
  {
    key: 'order',
    examples: ['order:latest', 'oldest', 'likes', 'views', 'relevance'],
  },
]

const LETTERS = ['a', 'b', 'c', 'd', 'e']

// A button with a list of the filters that the search box understands.
export function SearchHelp() {
  const { t } = useAppTranslation('components/forum/search/SearchHelp.tsx')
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
        {t('title')}
      </button>
      {open && (
        <div
          id={id}
          role="region"
          aria-label={t('title')}
          className={styles.popover}
        >
          <p className={styles.intro}>
            <Trans
              i18nKey="intro"
              ns="components/forum/search/SearchHelp.tsx"
              values={{ or: 'or' }}
              components={{ code: <code /> }}
            />
          </p>
          <dl className={styles.list}>
            {FILTERS.map(({ key, examples }) => (
              <div key={key} className={styles.item}>
                <dt>
                  {examples.length === 1 ? (
                    <code>{examples[0]}</code>
                  ) : (
                    <Trans
                      i18nKey={`examples.or${examples.length}`}
                      ns="components/forum/search/SearchHelp.tsx"
                      values={Object.fromEntries(
                        examples.map((example, i) => [LETTERS[i], example])
                      )}
                      components={{ code: <code /> }}
                    />
                  )}
                </dt>
                <dd>
                  <Trans
                    i18nKey={`meanings.${key}`}
                    ns="components/forum/search/SearchHelp.tsx"
                    values={{ after: 'after:', before: 'before:' }}
                    components={{ code: <code /> }}
                  />
                </dd>
              </div>
            ))}
          </dl>
        </div>
      )}
    </div>
  )
}
