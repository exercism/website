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
import { useAppTranslation } from '@/i18n/useAppTranslation'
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
  const { t } = useAppTranslation('components/forum/threads/CategoryCards.tsx')
  const [open, setOpen] = useState(false)
  const selectedTop = category?.parentId
    ? categories.find((c) => c.id === category.parentId) ?? category
    : category
  const kept = { mine, status, order, filter }
  const choose = (choices: ThreadListChoices) => {
    setOpen(false)
    visitList(choices)
  }

  // The area and track dropdowns for the selected category. Choosing one
  // loads its list, so the phone's menu closes.
  const filtersFor = (cat: ForumCategory) => {
    const areas = cat.subcategories ?? []
    return (
      <>
        {areas.length > 0 && (
          <div className={`${styles.select} ${fields.compact}`}>
            <ForumSelect<string>
              ariaLabel={t('areaOf', { category: cat.name })}
              choices={[
                { value: cat.id, label: t('allAreas') },
                ...areas.map(({ id, name }) => ({
                  value: id,
                  label: name,
                })),
              ]}
              value={category?.id ?? cat.id}
              onChange={(id) =>
                choose({
                  ...kept,
                  category: areas.find((area) => area.id === id) ?? cat,
                  track,
                  exercise,
                })
              }
            />
          </div>
        )}
        {category?.isTrackSpecific && (
          <div className={`${styles.select} ${fields.compact}`}>
            <ForumTracks>
              {(tracks) => (
                <TrackPicker
                  ariaLabel={t('track')}
                  anyLabel={t('anyTrack')}
                  tracks={tracks}
                  value={track}
                  current={selectedTrack}
                  onChange={(slug) =>
                    choose({ ...kept, category, track: slug })
                  }
                />
              )}
            </ForumTracks>
          </div>
        )}
      </>
    )
  }

  return (
    <nav aria-label={t('categories')} className={styles.filters}>
      <button
        type="button"
        className={styles.toggle}
        aria-expanded={open}
        aria-controls="forum-category-cards"
        onClick={() => setOpen(!open)}
      >
        {t('categories')}
        <ChevronDownIcon className={styles.toggleIcon} />
      </button>
      {/* On a phone, the selected category's dropdowns stay out from behind
          the button. */}
      {selectedTop && (
        <div className={styles.outside}>{filtersFor(selectedTop)}</div>
      )}
      <div
        id="forum-category-cards"
        data-testid="category-cards"
        className={`${styles.cards} ${open ? styles.open : ''}`}
        // Choosing a category, which is a link, closes the phone's menu.
        onClick={(event) => {
          if ((event.target as Element).closest('a')) setOpen(false)
        }}
      >
        <CategoryCard
          href={threadListPath(kept)}
          name={t('allThreads')}
          description={t('allThreadsDescription')}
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
              {/* On a wide screen the area and track dropdowns are in
                  the selected category's card. A phone has them under the
                  Categories button instead (see below). */}
              {isSelected && (
                <div className={styles.inCard}>{filtersFor(cat)}</div>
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
