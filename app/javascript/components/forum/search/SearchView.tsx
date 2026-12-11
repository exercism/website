import React from 'react'
import type { SearchIndexProps } from '@/components/forum/types'
import { formatCount } from '@/utils/forum/format'
import { searchPath, withPage } from '@/utils/forum/urls'
import { useAppTranslation } from '@/i18n/useAppTranslation'
import { EmptyState } from '../common/EmptyState'
import { Pagination } from '../common/Pagination'
import { SearchIcon } from '../icons'
import { PageHeading } from './PageHeading'
import { SearchForm } from './SearchForm'
import { SearchResults } from './SearchResults'
import styles from './SearchView.module.css'

export function SearchView({ results, categories, query }: SearchIndexProps) {
  const { t } = useAppTranslation('components/forum/search/SearchView.tsx')
  return (
    <div>
      <PageHeading title={t('title')} />
      <SearchForm categories={categories} query={query} />
      {results === null && <p className={styles.message}>{t('intro')}</p>}
      {results && results.results.length === 0 && (
        <EmptyState
          Icon={SearchIcon}
          title={t('noMatches.title')}
          text={t('noMatches.text')}
        />
      )}
      {results && results.results.length > 0 && (
        <>
          <p className={styles.count}>
            {t('results', {
              count: results.meta.totalCount,
              formattedCount: formatCount(results.meta.totalCount),
            })}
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
