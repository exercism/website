import React, { useState, type FormEvent } from 'react'
import { router } from '@inertiajs/react'
import type {
  ForumCategory,
  ForumTrackOption,
  SearchQuery,
} from '@/components/forum/types'
import { TrackPicker } from '@/components/forum/common/TrackPicker'
import fields from '@/components/forum/common/Fields.module.css'
import { searchPath } from '@/utils/forum/urls'
import styles from './SearchForm.module.css'

interface SearchFormProps {
  categories: ForumCategory[]
  tracks: ForumTrackOption[]
  query: SearchQuery
}

// It is also a plain GET form, so search works before any JavaScript has loaded.
export function SearchForm({ categories, tracks, query }: SearchFormProps) {
  const [track, setTrack] = useState(query.track ?? '')
  const handleSubmit = (event: FormEvent<HTMLFormElement>) => {
    event.preventDefault()
    const data = new FormData(event.currentTarget)
    const field = (name: string) => String(data.get(name) ?? '').trim()
    router.visit(
      searchPath({
        q: field('q'),
        category: field('category'),
        track: field('track'),
        resolved: data.has('resolved'),
      }),
      { only: ['results', 'query'], preserveState: true }
    )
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
          defaultValue={query.q}
          placeholder="Search threads and posts"
        />
        <button type="submit" className="btn-primary btn-s">
          Search
        </button>
      </div>
      <div className={styles.filters}>
        <div className={fields.select}>
          <label htmlFor="search-category" className={styles.label}>
            Category
          </label>
          <div className="c-select">
            <select
              id="search-category"
              name="category"
              defaultValue={query.category ?? ''}
            >
              <option value="">All categories</option>
              {categories.map((category) => (
                <optgroup key={category.id} label={category.name}>
                  <option value={category.path}>{category.name}</option>
                  {(category.subcategories ?? []).map((child) => (
                    <option key={child.id} value={child.path}>
                      {child.name}
                    </option>
                  ))}
                </optgroup>
              ))}
            </select>
          </div>
        </div>
        <div>
          <div className={styles.label} aria-hidden="true">
            Track
          </div>
          <TrackPicker
            ariaLabel="Track"
            anyLabel="Any track"
            tracks={tracks}
            value={track || null}
            onChange={(slug) => setTrack(slug ?? '')}
          />
          <input type="hidden" name="track" value={track} />
        </div>
        <label className={styles.checkbox}>
          <input
            type="checkbox"
            name="resolved"
            value="1"
            defaultChecked={query.resolved}
          />
          Resolved threads only
        </label>
      </div>
    </form>
  )
}
