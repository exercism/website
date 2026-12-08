import React, { type ComponentType, type ReactNode } from 'react'
import styles from './EmptyState.module.css'

// What a list says when it has nothing in it: an icon, a title and a line of
// text, with any buttons below.
export function EmptyState({
  Icon,
  title,
  text,
  children,
}: {
  Icon: ComponentType
  title: string
  text: string
  children?: ReactNode
}) {
  return (
    <div className={styles.empty} role="status">
      <span className={styles.icon}>
        <Icon />
      </span>
      <p className={styles.title}>{title}</p>
      <p className={styles.text}>{text}</p>
      {children && <div className={styles.actions}>{children}</div>}
    </div>
  )
}
