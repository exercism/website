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

// The pages to number: the first, the last, and five (or `inRow`) in a row
// around the current one, which move along at either end, so page 1 of 217
// shows 1 2 3 4 5 … 217. A gap of one page shows that page, and a longer gap
// shows "…".
export function pagesToShow(
  current: number,
  total: number,
  inRow = IN_ROW
): (number | null)[] {
  const before = Math.floor((inRow - 1) / 2)
  const start = Math.max(1, Math.min(current - before, total - inRow + 1))
  const end = Math.min(total, start + inRow - 1)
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

const IN_ROW = 5
// A phone numbers one page fewer, which leaves room for the arrows.
const IN_ROW_ON_PHONE = 4

type ShownItem = { page: number | null; on: 'both' | 'wide' | 'phone' }

// Both lists of pages in one, each item marked with the screens it shows on,
// because the server doesn't know the screen's width. A "…" belongs to the
// page after it.
export function itemsToShow(current: number, total: number): ShownItem[] {
  const lists = {
    wide: pagesToShow(current, total),
    phone: pagesToShow(current, total, IN_ROW_ON_PHONE),
  }
  const shown = (list: (number | null)[]) => {
    const pages = new Set<number>()
    const gapsBefore = new Set<number>()
    list.forEach((page, index) => {
      if (page === null) gapsBefore.add(list[index + 1] as number)
      else pages.add(page)
    })
    return { pages, gapsBefore }
  }
  const wide = shown(lists.wide)
  const phone = shown(lists.phone)
  const on = (inWide: boolean, onPhone: boolean): ShownItem['on'] =>
    inWide && onPhone ? 'both' : inWide ? 'wide' : 'phone'
  const items: ShownItem[] = []
  ;[...new Set([...wide.pages, ...phone.pages])]
    .sort((a, b) => a - b)
    .forEach((page) => {
      const gapWide = wide.gapsBefore.has(page)
      const gapPhone = phone.gapsBefore.has(page)
      if (gapWide || gapPhone)
        items.push({ page: null, on: on(gapWide, gapPhone) })
      items.push({ page, on: on(wide.pages.has(page), phone.pages.has(page)) })
    })
  return items
}

const onClass = {
  both: '',
  wide: styles.wideOnly,
  phone: styles.phoneOnly,
}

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
        {itemsToShow(current, total).map(({ page, on }, index) =>
          page === null ? (
            <li
              key={`gap-${index}`}
              className={`${styles.gap} ${onClass[on]}`}
              aria-hidden
            >
              …
            </li>
          ) : (
            <li key={page} className={onClass[on]}>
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
