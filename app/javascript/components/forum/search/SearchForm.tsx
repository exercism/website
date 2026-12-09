import React, { useEffect, useId, useState, type FormEvent } from 'react'
import { router } from '@inertiajs/react'
import type { ForumCategory, SearchQuery } from '@/components/forum/types'
import { useViewer } from '@/hooks/forum/use-viewer'
import { searchPath } from '@/utils/forum/urls'
import { useAppTranslation } from '@/i18n/useAppTranslation'
import { AdvancedSearch } from './AdvancedSearch'
import { SearchHelp } from './SearchHelp'
import styles from './SearchForm.module.css'

interface SearchFormProps {
  categories: ForumCategory[]
  query: SearchQuery
}

// The URL holds one q, with the words and filters in it. The advanced panel
// reads and writes that same text, so the box and the panel always agree.
// It is also a plain GET form, so search works before any JavaScript has loaded.
export function SearchForm({ categories, query }: SearchFormProps) {
  const { t } = useAppTranslation('components/forum/search/SearchForm.tsx')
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
          {t('label')}
        </label>
        <input
          id="search-q"
          name="q"
          type="search"
          className={styles.queryInput}
          value={text}
          onChange={(event) => setText(event.target.value)}
          placeholder={t('placeholder')}
        />
        <button type="submit" className="btn-primary btn-s">
          {t('search')}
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
          {advanced ? t('hideAdvanced') : t('showAdvanced')}
        </button>
        <SearchHelp />
      </div>
      {advanced && (
        <div id={panelId} className={styles.advanced}>
          <AdvancedSearch
            value={text}
            onChange={setText}
            categories={categories}
            signedIn={signedIn}
          />
        </div>
      )}
    </form>
  )
}
