import React, { type ReactNode } from 'react'
import styles from './PageHeading.module.css'

// The page's title, with anything given (such as Search tips) at its end.
export function PageHeading({
  title,
  children,
}: {
  title: string
  children?: ReactNode
}) {
  return (
    <div className={styles.heading}>
      <div>
        <h1 className={styles.title}>{title}</h1>
      </div>
      {children}
    </div>
  )
}
