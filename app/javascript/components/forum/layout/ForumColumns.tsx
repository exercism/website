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
  // the right otherwise.
  side?: 'start' | 'end'
  // On narrow screens the sidebar comes above the main column when this is
  // set, and below it otherwise. A sidebar on the left always comes first.
  sidebarFirst?: boolean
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
  sidebarFirst = false,
  sidebarWidth,
}: ForumColumnsProps) {
  const classes = [
    styles.columns,
    header ? styles.withHeader : '',
    side === 'start' ? styles.start : '',
    sidebarFirst ? styles.first : '',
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
