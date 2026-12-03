import React from 'react'
import { Link } from '@inertiajs/react'
import { ChevronLeftIcon } from '../icons'
import styles from './Breadcrumbs.module.css'

// A crumb without an href is the current page.
export interface Crumb {
  label: string
  href?: string
}

export function Breadcrumbs({
  crumbs,
  className,
}: {
  crumbs: Crumb[]
  className?: string
}) {
  return (
    <nav
      aria-label="Breadcrumb"
      className={`${styles.breadcrumbs} ${className ?? ''}`}
    >
      <ol>
        {crumbs.map((crumb, idx) => (
          <li key={`${idx}-${crumb.label}`}>
            {crumb.href ? (
              <Link href={crumb.href} className={styles.link}>
                <ChevronLeftIcon className={styles.back} />
                <span className={styles.label}>{crumb.label}</span>
              </Link>
            ) : (
              <span className={styles.current} aria-current="page">
                {crumb.label}
              </span>
            )}
          </li>
        ))}
      </ol>
    </nav>
  )
}
