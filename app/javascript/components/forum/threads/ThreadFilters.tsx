import React, { useState } from 'react'
import { Link, router } from '@inertiajs/react'
import type {
  ForumCategory,
  ForumTrackOption,
  MineFilter,
  PersonalThreadFilter,
  ThreadCounts,
  ThreadOrder,
} from '@/components/forum/types'
import { TrackPicker } from '@/components/forum/common/TrackPicker'
import { THREAD_LIST_PROPS } from '@/utils/forum/partial-reloads'
import { threadListPath } from '@/utils/forum/urls'
import { CategoryIcon } from '../categories/CategoryIcon'
import {
  categoryKind,
  toneClass,
  type CategoryKind,
} from '../categories/category-tone'
import { ChevronDownIcon } from '../icons'
import styles from './ThreadFilters.module.css'

interface ThreadFiltersProps {
  categories: ForumCategory[]
  // The category being listed: a top-level category, a subcategory (an area),
  // or null for all threads.
  category: ForumCategory | null
  counts: ThreadCounts
  tracks: ForumTrackOption[]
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
        <ChevronDownIcon className={styles.toggleIcon} />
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
          kind="all"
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
              kind={categoryKind(cat)}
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
                <div className={styles.track}>
                  <TrackPicker
                    ariaLabel="Track"
                    anyLabel="Any track"
                    generalLabel="General (no track)"
                    tracks={tracks}
                    value={track}
                    onChange={(slug) =>
                      router.get(
                        threadListPath({ ...kept, category, track: slug }),
                        {},
                        {
                          only: THREAD_LIST_PROPS,
                          preserveState: true,
                          preserveScroll: true,
                        }
                      )
                    }
                  />
                </div>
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
  // Picks the icon and colour. "all" is All threads.
  kind: CategoryKind | 'all'
  children?: React.ReactNode
}

function Card({
  href,
  name,
  description,
  count,
  current,
  moderatorsOnly,
  kind,
  children,
}: CardProps) {
  return (
    <div
      className={`${styles.card} ${current ? styles.current : ''} ${toneClass(
        kind
      )}`}
    >
      <Link
        href={href}
        only={THREAD_LIST_PROPS}
        preserveState
        className={styles.cardLink}
        aria-current={current ? 'page' : undefined}
      >
        <span className={styles.icon}>
          <CategoryIcon kind={kind} />
        </span>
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
