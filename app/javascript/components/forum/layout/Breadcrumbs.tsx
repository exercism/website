import React from 'react'
import { Link } from '@inertiajs/react'
import { ChevronLeftIcon, MessagesIcon } from '../icons'
import styles from './Breadcrumbs.module.css'

// The forum's name, and a name this short (a track), are never cut with an ellipsis.
const SHORT_LABEL = 12

export interface Crumb {
  label: string
  href: string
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
          <li
            key={`${idx}-${crumb.label}`}
            className={
              idx === 0 || crumb.label.length <= SHORT_LABEL
                ? styles.short
                : undefined
            }
          >
            <Link href={crumb.href} className={styles.link}>
              <ChevronLeftIcon className={styles.back} />
              {idx === 0 && <MessagesIcon className={styles.forumIcon} />}
              <span className={styles.label}>{crumb.label}</span>
            </Link>
          </li>
        ))}
      </ol>
    </nav>
  )
}
