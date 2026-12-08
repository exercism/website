import React from 'react'
import type { CSSProperties, ReactNode } from 'react'
import styles from './ForumColumns.module.css'

interface ForumColumnsProps {
  // Above both on narrow screens. On wide ones it is above the main column, with
  // the sidebar starting beside it.
  header?: ReactNode
  children: ReactNode
  sidebar: ReactNode
  // The sidebar is on the left on wide screens when side is "start", and on
  // the right otherwise. On narrow screens a left one comes above the main
  // column, and a right one below it.
  side?: 'start' | 'end'
  // The sidebar's width on wide screens, in pixels.
  sidebarWidth?: number
}

// The main column with a sidebar beside it on wide screens, and above or below
// it on narrow ones.
export function ForumColumns({
  header,
  children,
  sidebar,
  side = 'end',
  sidebarWidth,
}: ForumColumnsProps) {
  const classes = [
    styles.columns,
    header ? styles.withHeader : '',
    side === 'start' ? styles.start : '',
  ]
  return (
    <div
      className={classes.join(' ')}
      style={
        sidebarWidth
          ? ({ '--sidebar-width': `${sidebarWidth}px` } as CSSProperties)
          : undefined
      }
    >
      {header && <div className={styles.header}>{header}</div>}
      <div className={styles.main}>{children}</div>
      <aside className={styles.sidebar}>{sidebar}</aside>
    </div>
  )
}
