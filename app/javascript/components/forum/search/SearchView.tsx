import React from 'react'
import { router } from '@inertiajs/react'
import type { SearchIndexProps } from '@/components/forum/types'
import { formatCount } from '@/utils/forum/format'
import { searchPath, withPage } from '@/utils/forum/urls'
import { useAppTranslation } from '@/i18n/useAppTranslation'
import { EmptyState } from '../common/EmptyState'
import { Pagination } from '../common/Pagination'
import { SearchIcon } from '../icons'
import { PageHeading } from './PageHeading'
import { QuickSearch } from './QuickSearch'
import { SearchHelp } from './SearchHelp'
import { SearchResults } from './SearchResults'
import styles from './SearchView.module.css'

export function SearchView({ results, query }: SearchIndexProps) {
  const { t } = useAppTranslation('components/forum/search/SearchView.tsx')
  return (
    <div>
      <PageHeading title={t('title')}>
        <div className={styles.tips}>
          <SearchHelp />
        </div>
      </PageHeading>
      {/* The forum's search bar, as on every other page, with the results on
          this page in place of a modal. */}
      <div className={styles.searchBar}>
        <QuickSearch
          id="search-page-q"
          initialQuery={query.q}
          onSearch={(q) =>
            router.visit(searchPath({ q }), {
              only: ['results', 'query'],
              preserveState: true,
            })
          }
        />
      </div>
      {results && results.results.length > 0 && (
        <p className={styles.count}>
          {t('results', {
            count: results.meta.totalCount,
            formattedCount: formatCount(results.meta.totalCount),
          })}
        </p>
      )}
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
