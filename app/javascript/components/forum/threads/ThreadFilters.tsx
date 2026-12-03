import React, { useState } from 'react'
import { Link, router } from '@inertiajs/react'
import type {
  ForumCategory,
  ForumTrack,
  MineFilter,
  PersonalThreadFilter,
  ThreadCounts,
  ThreadOrder,
} from '@/components/forum/types'
import { THREAD_LIST_PROPS } from '@/utils/forum/partial-reloads'
import { threadListPath } from '@/utils/forum/urls'
import styles from './ThreadFilters.module.css'

interface ThreadFiltersProps {
  categories: ForumCategory[]
  // The category being listed: a top-level category, a subcategory (an area),
  // or null for all threads.
  category: ForumCategory | null
  counts: ThreadCounts
  tracks: ForumTrack[]
  track: string | null
  mine: MineFilter[]
  order: ThreadOrder
  filter: PersonalThreadFilter | null
}

// The cards on the left of the thread list. Choosing a category goes to its
// list and resets the track. The other filters stay.
export function ThreadFilters({
  categories,
  category,
  counts,
  tracks,
  track,
  mine,
  order,
  filter,
}: ThreadFiltersProps) {
  const [open, setOpen] = useState(false)
  const selectedTop = category?.parentId
    ? categories.find((c) => c.id === category.parentId) ?? category
    : category
  const kept = { mine, order, filter }

  return (
    <nav aria-label="Categories" className={styles.filters}>
      <button
        type="button"
        className={styles.toggle}
        aria-expanded={open}
        aria-controls="forum-category-cards"
        onClick={() => setOpen(!open)}
      >
        Categories and filters
      </button>
      <div
        id="forum-category-cards"
        className={`${styles.cards} ${open ? styles.open : ''}`}
      >
        <Card
          href={threadListPath(kept)}
          name="All threads"
          description="Everything, newest activity first."
          count={counts.all}
          current={category === null}
        />
        {categories.map((cat) => {
          const isSelected = selectedTop?.id === cat.id
          const areas = cat.subcategories ?? []
          return (
            <Card
              key={cat.id}
              href={threadListPath({ ...kept, category: cat })}
              name={cat.name}
              description={cat.description}
              count={counts.categories[cat.id] ?? 0}
              current={isSelected}
              moderatorsOnly={cat.isStaffOnly}
            >
              {isSelected && areas.length > 0 && (
                <div
                  role="group"
                  aria-label={`Areas of ${cat.name}`}
                  className={styles.areas}
                >
                  <AreaChip
                    href={threadListPath({ ...kept, category: cat, track })}
                    label="All areas"
                    pressed={category?.id === cat.id}
                  />
                  {areas.map((area) => (
                    <AreaChip
                      key={area.id}
                      href={threadListPath({ ...kept, category: area, track })}
                      label={area.name}
                      pressed={category?.id === area.id}
                    />
                  ))}
                </div>
              )}
              {isSelected && category?.isTrackSpecific && (
                <label className={styles.track}>
                  Track
                  <select
                    value={track ?? ''}
                    onChange={(event) =>
                      router.get(
                        threadListPath({
                          ...kept,
                          category,
                          track: event.target.value || null,
                        }),
                        {},
                        {
                          only: THREAD_LIST_PROPS,
                          preserveState: true,
                          preserveScroll: true,
                        }
                      )
                    }
                  >
                    <option value="">Any track</option>
                    <option value="general">General (no track)</option>
                    {tracks.map((t) => (
                      <option key={t.slug} value={t.slug}>
                        {t.title}
                      </option>
                    ))}
                  </select>
                </label>
              )}
            </Card>
          )
        })}
      </div>
    </nav>
  )
}

interface CardProps {
  href: string
  name: string
  description?: string | null
  count: number
  current: boolean
  moderatorsOnly?: boolean
  children?: React.ReactNode
}

function Card({
  href,
  name,
  description,
  count,
  current,
  moderatorsOnly,
  children,
}: CardProps) {
  return (
    <div className={`${styles.card} ${current ? styles.current : ''}`}>
      <Link
        href={href}
        only={THREAD_LIST_PROPS}
        preserveState
        className={styles.cardLink}
        aria-current={current ? 'page' : undefined}
      >
        <span className={styles.cardText}>
          <span className={styles.cardHead}>
            <span className={styles.name}>
              {name}
              {moderatorsOnly && (
                <span className={styles.moderators}>Moderators</span>
              )}
            </span>
            <span className={styles.count}>{count}</span>
          </span>
          {description && (
            <span className={styles.description}>{description}</span>
          )}
        </span>
      </Link>
      {children}
    </div>
  )
}

function AreaChip({
  href,
  label,
  pressed,
}: {
  href: string
  label: string
  pressed: boolean
}) {
  return (
    <Link
      href={href}
      only={THREAD_LIST_PROPS}
      preserveState
      className={`${styles.area} ${pressed ? styles.areaOn : ''}`}
      aria-current={pressed ? 'page' : undefined}
    >
      {label}
    </Link>
  )
}
