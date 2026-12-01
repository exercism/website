import React from 'react'
import { Link } from '@inertiajs/react'
import type { ForumCategory } from '@/components/forum/types'
import { categoryPath } from '@/utils/forum/urls'
import { pluralize } from '@/utils/forum/format'
import styles from './SubcategoryList.module.css'

export function SubcategoryList({
  categories,
}: {
  categories: ForumCategory[]
}) {
  if (categories.length === 0) {
    return null
  }
  return (
    <ul className={styles.grid}>
      {categories.map((category) => (
        <li key={category.id}>
          <Link href={categoryPath(category)} className={styles.card}>
            <span className={styles.name}>{category.name}</span>
            {category.description && (
              <span className={styles.description}>{category.description}</span>
            )}
            <span className={styles.count}>
              {pluralize(category.threads_count, 'thread')}
            </span>
          </Link>
        </li>
      ))}
    </ul>
  )
}
