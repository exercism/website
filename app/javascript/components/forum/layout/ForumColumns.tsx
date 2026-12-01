import React from 'react'
import type { ReactNode } from 'react'
import styles from './ForumColumns.module.css'

// The main column with a sidebar beside it on wide screens and below it on
// narrow ones.
export function ForumColumns({
  children,
  sidebar,
}: {
  children: ReactNode
  sidebar: ReactNode
}) {
  return (
    <div className={styles.columns}>
      <div className={styles.main}>{children}</div>
      <aside className={styles.sidebar}>{sidebar}</aside>
    </div>
  )
}
