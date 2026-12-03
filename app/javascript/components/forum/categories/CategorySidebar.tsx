import React from 'react'
import { Link } from '@inertiajs/react'
import type { ForumCategory } from '@/components/forum/types'
import { categoryPath } from '@/utils/forum/urls'
import styles from './CategorySidebar.module.css'

interface CategorySidebarProps {
  categories: ForumCategory[]
  // The path of the category being viewed, to highlight it.
  activePath?: string
}

export function CategorySidebar({
  categories,
  activePath,
}: CategorySidebarProps) {
  return (
    <nav className={styles.sidebar} aria-label="Categories">
      <h2 className={styles.heading}>Categories</h2>
      <ul className={styles.list}>
        {categories.map((category) => (
          <li key={category.id}>
            <CategoryLink
              category={category}
              active={category.path === activePath}
            />
            {(category.subcategories ?? []).length > 0 && (
              <ul className={styles.children}>
                {(category.subcategories ?? []).map((child) => (
                  <li key={child.id}>
                    <CategoryLink
                      category={child}
                      active={child.path === activePath}
                    />
                  </li>
                ))}
              </ul>
            )}
          </li>
        ))}
      </ul>
    </nav>
  )
}

function CategoryLink({
  category,
  active,
}: {
  category: ForumCategory
  active: boolean
}) {
  return (
    <Link
      href={categoryPath(category)}
      className={`${styles.link} ${active ? styles.active : ''}`}
      aria-current={active ? 'page' : undefined}
    >
      <span>
        {category.name}
        {category.isStaffOnly && (
          <span className={styles.staffOnly}>Moderators</span>
        )}
      </span>
      <span className={styles.count}>{category.threadsCount}</span>
    </Link>
  )
}
