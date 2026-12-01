import React from 'react'
import { Link } from '@inertiajs/react'
import type { PaginationMeta } from '@/components/forum/types'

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
  meta: { current_page: current, total_pages: total },
  hrefFor,
  only,
}: PaginationProps) {
  if (total <= 1) {
    return null
  }
  return (
    <nav className="c-pagination" aria-label="Pagination">
      <div className="--pagination-lhs">
        {current > 1 && (
          <Link href={hrefFor(current - 1)} only={only} rel="prev">
            Previous
          </Link>
        )}
      </div>
      <span className="text-14 text-textColor6">
        Page {current} of {total}
      </span>
      <div className="--pagination-rhs">
        {current < total && (
          <Link href={hrefFor(current + 1)} only={only} rel="next">
            Next
          </Link>
        )}
      </div>
    </nav>
  )
}
