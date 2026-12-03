import React from 'react'
import type { SearchIndexProps } from '@/components/forum/types'
import { pluralize } from '@/utils/forum/format'
import { forumPath, searchPath, withPage } from '@/utils/forum/urls'
import { Pagination } from '../common/Pagination'
import { Breadcrumbs } from '../layout/Breadcrumbs'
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
      <Breadcrumbs crumbs={[{ label: 'Forum', href: forumPath() }]} />
      <PageHeading title="Search the forum" />
      <SearchForm categories={categories} tracks={tracks} query={query} />
      {results === null && (
        <p className={styles.message}>
          Type something to search threads and posts.
        </p>
      )}
      {results && results.results.length === 0 && (
        <p className={styles.message}>
          Nothing matched &ldquo;{query.q}&rdquo;. Try fewer or different words.
        </p>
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
