import React from 'react'
import { Link } from '@inertiajs/react'
import type { ForumCategoryRef } from '@/components/forum/types'
import { categoryPath } from '@/utils/forum/urls'
import { categoryToneClass } from './category-tone'
import styles from './CategoryLabel.module.css'

export function CategoryLabel({ category }: { category: ForumCategoryRef }) {
  return (
    <Link
      href={categoryPath(category)}
      className={`${styles.label} ${categoryToneClass(category)}`}
    >
      {category.parent
        ? `${category.parent.name} › ${category.name}`
        : category.name}
    </Link>
  )
}
