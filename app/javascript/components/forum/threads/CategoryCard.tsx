import React from 'react'
import { CategoryIcon } from '../categories/CategoryIcon'
import { toneClass, type CategoryKind } from '../categories/category-tone'
import { ThreadListLink } from './ThreadListLink'
import { useAppTranslation } from '@/i18n/useAppTranslation'
import styles from './CategoryCard.module.css'

interface CategoryCardProps {
  href: string
  name: string
  description?: string | null
  // The threads that wait for the user. Nothing shows for none.
  count?: number
  current: boolean
  // Picks the icon and colour. "all" is All threads.
  kind: CategoryKind | 'all'
  children?: React.ReactNode
}

// One card on the left of the thread list, which links to the category's list.
// The selected category's card holds its area and track dropdowns.
export function CategoryCard({
  href,
  name,
  description,
  count,
  current,
  kind,
  children,
}: CategoryCardProps) {
  const { t } = useAppTranslation('components/forum/threads/CategoryCard.tsx')
  return (
    <div
      className={`${styles.card} ${current ? styles.current : ''} ${toneClass(
        kind
      )}`}
    >
      <ThreadListLink
        href={href}
        className={styles.cardLink}
        aria-current={current ? 'page' : undefined}
      >
        <span className={styles.icon}>
          <CategoryIcon kind={kind} />
        </span>
        <span className={styles.cardText}>
          <span className={styles.cardHead}>
            <span className={styles.name}>{name}</span>
            {!!count && (
              <span className={styles.count}>
                <span aria-hidden="true">{count}</span>
                <span className="sr-only">{t('unreadOrNew', { count })}</span>
              </span>
            )}
          </span>
          {description && (
            <span className={styles.description}>{description}</span>
          )}
        </span>
      </ThreadListLink>
      {children}
    </div>
  )
}
