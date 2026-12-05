import React, { useState, type FormEvent } from 'react'
import { router } from '@inertiajs/react'
import type {
  ForumCategory,
  ForumTrackOption,
  SearchQuery,
} from '@/components/forum/types'
import { TrackPicker } from '@/components/forum/common/TrackPicker'
import {
  ForumSelect,
  categoryChoices,
} from '@/components/forum/common/ForumSelect'
import { searchPath } from '@/utils/forum/urls'
import styles from './SearchForm.module.css'

interface SearchFormProps {
  categories: ForumCategory[]
  tracks: ForumTrackOption[]
  query: SearchQuery
}

// It is also a plain GET form, so search works before any JavaScript has loaded.
export function SearchForm({ categories, tracks, query }: SearchFormProps) {
  const [category, setCategory] = useState(query.category ?? '')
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
        after: field('after'),
        before: field('before'),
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
        <div>
          <div className={styles.label} aria-hidden="true">
            Category
          </div>
          <ForumSelect<string>
            ariaLabel="Category"
            choices={[
              { value: '', label: 'All categories' },
              ...categoryChoices(categories, (category) => category.path),
            ]}
            value={category}
            onChange={setCategory}
          />
          <input type="hidden" name="category" value={category} />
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
        <div>
          <label htmlFor="search-after" className={styles.label}>
            Posted after
          </label>
          <input
            id="search-after"
            name="after"
            type="date"
            className={styles.dateInput}
            defaultValue={query.after ?? ''}
          />
        </div>
        <div>
          <label htmlFor="search-before" className={styles.label}>
            Posted before
          </label>
          <input
            id="search-before"
            name="before"
            type="date"
            className={styles.dateInput}
            defaultValue={query.before ?? ''}
          />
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
