import React, { useEffect, useId, useState, type FormEvent } from 'react'
import { router } from '@inertiajs/react'
import type {
  ForumCategory,
  ForumTrackOption,
  SearchQuery,
} from '@/components/forum/types'
import { useViewer } from '@/hooks/forum/use-viewer'
import { searchPath } from '@/utils/forum/urls'
import { AdvancedSearch } from './AdvancedSearch'
import { SearchHelp } from './SearchHelp'
import styles from './SearchForm.module.css'

interface SearchFormProps {
  categories: ForumCategory[]
  tracks: ForumTrackOption[]
  query: SearchQuery
}

// The URL holds one q, with the words and filters in it. The advanced panel
// reads and writes that same text, so the box and the panel always agree.
// It is also a plain GET form, so search works before any JavaScript has loaded.
export function SearchForm({ categories, tracks, query }: SearchFormProps) {
  const [text, setText] = useState(query.q)
  const [advanced, setAdvanced] = useState(false)
  const panelId = useId()
  // A new search (Back and Forward, for example) brings a new q to this page.
  useEffect(() => setText(query.q), [query.q])
  // The filters modal comes here with #filters if it can't load.
  useEffect(() => {
    if (window.location.hash === '#filters') {
      setAdvanced(true)
    }
  }, [])

  const signedIn = !!useViewer()

  const handleSubmit = (event: FormEvent<HTMLFormElement>) => {
    event.preventDefault()
    router.visit(searchPath({ q: text.trim() }), {
      only: ['results', 'query'],
      preserveState: true,
    })
  }

  return (
    <form
      action={searchPath()}
      method="get"
      className={styles.form}
      role="search"
      onSubmit={handleSubmit}
    >
      <div className={styles.queryRow}>
        <label htmlFor="search-q" className="sr-only">
          Search for
        </label>
        <input
          id="search-q"
          name="q"
          type="search"
          className={styles.queryInput}
          value={text}
          onChange={(event) => setText(event.target.value)}
          placeholder="Search threads and posts"
        />
        <button type="submit" className="btn-primary btn-s">
          Search
        </button>
      </div>
      <div className={styles.tools}>
        <button
          type="button"
          className={styles.toggle}
          aria-expanded={advanced}
          aria-controls={panelId}
          onClick={() => setAdvanced(!advanced)}
        >
          {advanced ? 'Hide advanced search' : 'Advanced search'}
        </button>
        <SearchHelp />
      </div>
      {advanced && (
        <div id={panelId} className={styles.advanced}>
          <AdvancedSearch
            value={text}
            onChange={setText}
            categories={categories}
            tracks={tracks}
            signedIn={signedIn}
          />
        </div>
      )}
    </form>
  )
}
