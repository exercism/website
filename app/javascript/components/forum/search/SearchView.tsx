import React from 'react'
import type { SearchIndexProps } from '@/components/forum/types'
import { pluralize } from '@/utils/forum/format'
import { searchPath, withPage } from '@/utils/forum/urls'
import { EmptyState } from '../common/EmptyState'
import { Pagination } from '../common/Pagination'
import { SearchIcon } from '../icons'
import { PageHeading } from '../layout/PageHeading'
import { SearchForm } from './SearchForm'
import { SearchResults } from './SearchResults'
import styles from './SearchView.module.css'

export function SearchView({
  results,
  categories,
  tracks,
  query,
}: SearchIndexProps) {
  return (
    <div className={styles.page}>
      <PageHeading title="Search the forum" />
      <SearchForm categories={categories} tracks={tracks} query={query} />
      {results === null && (
        <p className={styles.message}>
          Type something to search threads and posts, or use the advanced search
          to filter them.
        </p>
      )}
      {results && results.results.length === 0 && (
        <EmptyState
          Icon={SearchIcon}
          title={`Nothing matched \u201c${query.q}\u201d`}
          text="Try fewer words or fewer filters."
        />
      )}
      {results && results.results.length > 0 && (
        <>
          <p className={styles.count}>
            {pluralize(results.meta.totalCount, 'result')}
          </p>
          <SearchResults results={results.results} />
          <Pagination
            meta={results.meta}
            hrefFor={(page) => withPage(searchPath(query), page)}
            only={['results']}
          />
        </>
      )}
    </div>
  )
}
