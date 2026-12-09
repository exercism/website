import React, { useState } from 'react'
import type {
  ForumCategory,
  ForumTrack,
  MineFilter,
  PersonalThreadFilter,
  ThreadCounts,
  ThreadOrder,
  ThreadStatus,
} from '@/components/forum/types'
import { ForumSelect } from '@/components/forum/common/ForumSelect'
import { ForumTracks } from '@/components/forum/common/ForumTracks'
import { TrackPicker } from '@/components/forum/common/TrackPicker'
import { visitThreadList } from '@/utils/forum/partial-reloads'
import { threadListPath, type ThreadListChoices } from '@/utils/forum/urls'
import { categoryKind } from '../categories/category-tone'
import fields from '../common/Fields.module.css'
import { ChevronDownIcon } from '../icons'
import { CategoryCard } from './CategoryCard'
import styles from './CategoryCards.module.css'

interface CategoryCardsProps {
  categories: ForumCategory[]
  // The category being listed: a top-level category, a subcategory (an area),
  // or null for all threads.
  category: ForumCategory | null
  counts: ThreadCounts | null
  track: string | null
  // The track, when the list is of one track's threads.
  selectedTrack: ForumTrack | null
  // The exercise's slug, when the list is of one exercise's threads.
  exercise?: string | null
  mine: MineFilter[]
  status: ThreadStatus | null
  order: ThreadOrder
  filter: PersonalThreadFilter | null
}

// The cards on the left of the thread list. Choosing a category goes to its
// list and resets the track and exercise. Choosing an area keeps them, and
// choosing a track resets the exercise. The other filters stay.
export function CategoryCards({
  categories,
  category,
  counts,
  track,
  selectedTrack,
  exercise = null,
  mine,
  status,
  order,
  filter,
}: CategoryCardsProps) {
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
        <CategoryCard
          href={threadListPath(kept)}
          name="All threads"
          description="Everything, newest activity first."
          count={counts?.all}
          current={category === null}
          kind="all"
        />
        {categories.map((cat) => {
          const isSelected = selectedTop?.id === cat.id
          const areas = cat.subcategories ?? []
          return (
            <CategoryCard
              key={cat.id}
              href={threadListPath({ ...kept, category: cat })}
              name={cat.name}
              description={cat.description}
              count={counts?.categories.find(({ id }) => id === cat.id)?.count}
              current={isSelected}
              kind={categoryKind(cat)}
            >
              {isSelected && areas.length > 0 && (
                <div className={`${styles.select} ${fields.compact}`}>
                  <ForumSelect<string>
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
                <div className={`${styles.select} ${fields.compact}`}>
                  <ForumTracks>
                    {(tracks) => (
                      <TrackPicker
                        ariaLabel="Track"
                        anyLabel="Any track"
                        tracks={tracks}
                        value={track}
                        current={selectedTrack}
                        onChange={(slug) =>
                          visitList({ ...kept, category, track: slug })
                        }
                      />
                    )}
                  </ForumTracks>
                </div>
              )}
            </CategoryCard>
          )
        })}
      </div>
    </nav>
  )
}

function visitList(choices: ThreadListChoices): void {
  visitThreadList(threadListPath(choices))
}
