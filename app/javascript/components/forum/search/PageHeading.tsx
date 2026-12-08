import React from 'react'
import styles from './PageHeading.module.css'

export function PageHeading({ title }: { title: string }) {
  return (
    <div className={styles.heading}>
      <div>
        <h1 className={styles.title}>{title}</h1>
      </div>
    </div>
  )
}
