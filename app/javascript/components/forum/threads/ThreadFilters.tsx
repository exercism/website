import React, { useState } from 'react'
import { Link, router } from '@inertiajs/react'
import type {
  ForumCategory,
  ForumTrackOption,
  MineFilter,
  PersonalThreadFilter,
  ThreadCounts,
  ThreadOrder,
  ThreadStatus,
} from '@/components/forum/types'
import { ForumSelect } from '@/components/forum/common/ForumSelect'
import { TrackPicker } from '@/components/forum/common/TrackPicker'
import { THREAD_LIST_PROPS } from '@/utils/forum/partial-reloads'
import { threadListPath, type ThreadListChoices } from '@/utils/forum/urls'
import { CategoryIcon } from '../categories/CategoryIcon'
import {
  categoryKind,
  toneClass,
  type CategoryKind,
} from '../categories/category-tone'
import fields from '../common/Fields.module.css'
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
  // The exercise's slug, when the list is of one exercise's threads.
  exercise?: string | null
  mine: MineFilter[]
  status: ThreadStatus | null
  order: ThreadOrder
  filter: PersonalThreadFilter | null
  // Shown at the bottom of the selected category's card: the Watch switch.
  selectedExtra?: React.ReactNode
}

// The cards on the left of the thread list. Choosing a category goes to its
// list and resets the track and exercise. Choosing an area keeps them, and
// choosing a track resets the exercise. The other filters stay.
export function ThreadFilters({
  categories,
  category,
  counts,
  tracks,
  track,
  exercise = null,
  mine,
  status,
  order,
  filter,
  selectedExtra,
}: ThreadFiltersProps) {
  const [open, setOpen] = useState(false)
  const selectedTop = category?.parentId
    ? categories.find((c) => c.id === category.parentId) ?? category
    : category
  const kept = { mine, status, order, filter }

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
                <div className={`${styles.track} ${fields.compact}`}>
                  <ForumSelect<number>
                    ariaLabel={`Area of ${cat.name}`}
                    choices={[
                      { value: cat.id, label: 'All areas' },
                      ...areas.map(({ id, name }) => ({
                        value: id,
                        label: name,
                      })),
                    ]}
                    value={category?.id ?? cat.id}
                    onChange={(id) =>
                      visitList({
                        ...kept,
                        category: areas.find((area) => area.id === id) ?? cat,
                        track,
                        exercise,
                      })
                    }
                  />
                </div>
              )}
              {isSelected && category?.isTrackSpecific && (
                <div className={`${styles.track} ${fields.compact}`}>
                  <TrackPicker
                    ariaLabel="Track"
                    anyLabel="Any track"
                    tracks={tracks}
                    value={track}
                    onChange={(slug) =>
                      visitList({ ...kept, category, track: slug })
                    }
                  />
                </div>
              )}
              {isSelected && selectedExtra}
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

function visitList(choices: ThreadListChoices): void {
  router.get(
    threadListPath(choices),
    {},
    { only: THREAD_LIST_PROPS, preserveState: true, preserveScroll: true }
  )
}
