import React, { type ComponentType } from 'react'
import { Link } from '@inertiajs/react'
import styles from './TaskListCard.module.css'

interface TaskListCardProps {
  href: string
  name: string
  description: string
  Icon: ComponentType<{ className?: string }>
  // How many tasks the list has. Nothing shows for a signed-out visitor.
  count?: number
  current: boolean
  // A signed-out visitor's personal lists go to sign in, which isn't an
  // Inertia page.
  isExternal?: boolean
}

// One card on the left of the tasks, which links to a list of them.
export function TaskListCard({
  href,
  name,
  description,
  Icon,
  count,
  current,
  isExternal = false,
}: TaskListCardProps) {
  const LinkTag = isExternal ? 'a' : Link
  return (
    <div className={`${styles.card} ${current ? styles.current : ''}`}>
      <LinkTag
        href={href}
        className={styles.cardLink}
        aria-current={current ? 'page' : undefined}
      >
        <span className={styles.icon}>
          <Icon />
        </span>
        <span className={styles.cardText}>
          <span className={styles.cardHead}>
            <span className={styles.name}>{name}</span>
            {count !== undefined && (
              <span className={styles.count}>{count}</span>
            )}
          </span>
          <span className={styles.description}>{description}</span>
        </span>
      </LinkTag>
    </div>
  )
}
