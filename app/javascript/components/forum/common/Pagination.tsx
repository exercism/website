import React from 'react'
import { Link } from '@inertiajs/react'
import type { PaginationMeta } from '@/components/forum/types'
import { useAppTranslation } from '@/i18n/useAppTranslation'

interface PaginationProps {
  meta: PaginationMeta
  // Builds the link for a page number.
  hrefFor: (page: number) => string
  // The props that differ between pages.
  only: string[]
}

// The site's own Pagination uses buttons. These are links, so that search
// engines can follow them.
export function Pagination({
  meta: { currentPage: current, totalPages: total },
  hrefFor,
  only,
}: PaginationProps) {
  const { t } = useAppTranslation('components/forum/common/Pagination.tsx')
  if (total <= 1) {
    return null
  }
  return (
    <nav className="c-pagination" aria-label={t('pagination')}>
      <div className="--pagination-lhs">
        {current > 1 && (
          <Link href={hrefFor(current - 1)} only={only} rel="prev">
            {t('previous')}
          </Link>
        )}
      </div>
      <span className="text-14 text-textColor6">
        {t('pageOf', { current, total })}
      </span>
      <div className="--pagination-rhs">
        {current < total && (
          <Link href={hrefFor(current + 1)} only={only} rel="next">
            {t('next')}
          </Link>
        )}
      </div>
    </nav>
  )
}
