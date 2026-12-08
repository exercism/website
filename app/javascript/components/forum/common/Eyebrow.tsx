import React, { type ReactNode } from 'react'
import styles from './Eyebrow.module.css'

// The small purple line above a page's title.
export function Eyebrow({ children }: { children: ReactNode }) {
  return <p className={styles.eyebrow}>{children}</p>
}
