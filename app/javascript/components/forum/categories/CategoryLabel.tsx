import React from 'react'
import type { ForumCategoryRef } from '@/components/forum/types'
import { categoryToneClass } from './category-tone'
import styles from './CategoryLabel.module.css'

// A thread's category. It is only a label, as it is always inside the thread's
// link.
export function CategoryLabel({ category }: { category: ForumCategoryRef }) {
  return (
    <span className={`${styles.label} ${categoryToneClass(category)}`}>
      {category.parent
        ? `${category.parent.name} › ${category.name}`
        : category.name}
    </span>
  )
}
