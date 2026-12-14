import React from 'react'
import { Link } from '@inertiajs/react'
import type { PaginationMeta } from '@/components/forum/types'
import { useAppTranslation } from '@/i18n/useAppTranslation'
import { ChevronLeftIcon, ChevronRightIcon } from '../icons'
import styles from './Pagination.module.css'

type PaginationProps = { meta: PaginationMeta } & PageTarget

type PageTarget =
  | {
      // Builds the link for a page number.
      hrefFor: (page: number) => string
      // The props that differ between pages.
      only: string[]
    }
  // Changes the page without a visit, as in the search modal.
  | { onPageChange: (page: number) => void }

// The pages to number: the first, the last, and five in a row around the
// current one, which move along at either end, so page 1 of 217 shows
// 1 2 3 4 5 … 217. A gap of one page shows that page, and a longer gap
// shows "…".
export function pagesToShow(current: number, total: number): (number | null)[] {
  const start = Math.max(1, Math.min(current - AROUND, total - AROUND * 2))
  const end = Math.min(total, start + AROUND * 2)
  const wanted = new Set([1, total])
  for (let page = start; page <= end; page++) wanted.add(page)
  const pages = [...wanted].sort((a, b) => a - b)
  const shown: (number | null)[] = []
  pages.forEach((page, index) => {
    const previous = pages[index - 1]
    if (previous !== undefined && page - previous === 2) {
      shown.push(page - 1)
    } else if (previous !== undefined && page - previous > 2) {
      shown.push(null)
    }
    shown.push(page)
  })
  return shown
}

const AROUND = 2

// The site's own Pagination uses buttons. These are links where pages have
// URLs, so that search engines can follow them.
export function Pagination({
  meta: { currentPage: current, totalPages: total },
  ...target
}: PaginationProps) {
  const { t } = useAppTranslation('components/forum/common/Pagination.tsx')
  if (total <= 1) {
    return null
  }
  return (
    <nav className={styles.pagination} aria-label={t('pagination')}>
      {current > 1 ? (
        <PageControl
          target={target}
          page={current - 1}
          rel="prev"
          className={styles.step}
        >
          <ChevronLeftIcon className={styles.stepIcon} />
          <span className={styles.stepLabel}>{t('previous')}</span>
        </PageControl>
      ) : (
        <span />
      )}
      <ol className={styles.pages}>
        {pagesToShow(current, total).map((page, index) =>
          page === null ? (
            <li key={`gap-${index}`} className={styles.gap} aria-hidden>
              …
            </li>
          ) : (
            <li key={page}>
              {page === current ? (
                <span
                  className={`${styles.page} ${styles.current}`}
                  aria-current="page"
                  aria-label={t('pageOf', { current, total })}
                >
                  {page}
                </span>
              ) : (
                <PageControl
                  target={target}
                  page={page}
                  className={styles.page}
                  aria-label={t('page', { page })}
                >
                  {page}
                </PageControl>
              )}
            </li>
          )
        )}
      </ol>
      {current < total ? (
        <PageControl
          target={target}
          page={current + 1}
          rel="next"
          className={styles.step}
        >
          <span className={styles.stepLabel}>{t('next')}</span>
          <ChevronRightIcon className={styles.stepIcon} />
        </PageControl>
      ) : (
        <span />
      )}
    </nav>
  )
}

function PageControl({
  target,
  page,
  rel,
  children,
  ...props
}: {
  target: PageTarget
  page: number
  rel?: string
  className: string
  'aria-label'?: string
  children: React.ReactNode
}) {
  if ('onPageChange' in target) {
    return (
      <button
        type="button"
        onClick={() => target.onPageChange(page)}
        {...props}
      >
        {children}
      </button>
    )
  }
  return (
    <Link href={target.hrefFor(page)} only={target.only} rel={rel} {...props}>
      {children}
    </Link>
  )
}
