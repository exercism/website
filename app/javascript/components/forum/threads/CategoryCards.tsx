import React from 'react'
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
import { LocalePicker } from '@/components/forum/common/LocalePicker'
import { TrackPicker } from '@/components/forum/common/TrackPicker'
import { visitThreadList } from '@/utils/forum/partial-reloads'
import { threadListPath, type ThreadListChoices } from '@/utils/forum/urls'
import { categoryKind, categoryToneClass } from '../categories/category-tone'
import fields from '../common/Fields.module.css'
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
  // The language's code, when the list is of one language's threads.
  locale?: string | null
  mine: MineFilter[]
  status: ThreadStatus | null
  order: ThreadOrder
  filter: PersonalThreadFilter | null
}

// The cards on the left of the thread list. Choosing a category goes to its
// list and resets the track and exercise. Choosing an area keeps them if the
// area is about tracks, and choosing a track resets the exercise. The other
// filters stay. A language only applies to Translation, so choosing anything
// else drops it.
export function CategoryCards({
  categories,
  category,
  counts,
  track,
  selectedTrack,
  exercise = null,
  locale = null,
  mine,
  status,
  order,
  filter,
}: CategoryCardsProps) {
  const { t } = useAppTranslation('components/forum/threads/CategoryCards.tsx')
  // The selected top-level category, from the list, which has its areas. The
  // page's own copy of the category doesn't.
  const selectedTop = category
    ? categories.find((c) => c.id === (category.parentId ?? category.id)) ??
      category
    : null
  const kept = { mine, status, order, filter }

  // The area dropdown for the selected category, and the track or language
  // dropdown for the selected category or area. A phone has the areas in its
  // categories dropdown instead.
  const filtersFor = (cat: ForumCategory, withAreas = true) => {
    const areas = withAreas ? cat.subcategories ?? [] : []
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
                    visitList({ ...kept, category, track: slug })
                  }
                />
              )}
            </ForumTracks>
          </div>
        )}
        {category?.isLocaleSpecific && category.locales && (
          <div className={`${styles.select} ${fields.compact}`}>
            <LocalePicker
              ariaLabel={t('language')}
              noneLabel={t('anyLanguage')}
              locales={category.locales}
              value={locale}
              onChange={(code) =>
                visitList({ ...kept, category, locale: code })
              }
            />
          </div>
        )}
      </>
    )
  }

  return (
    <nav aria-label={t('categories')} className={styles.filters}>
      {/* On a phone, a dropdown of the categories takes the cards' place. */}
      <div className={`${styles.phoneSelect} ${fields.compact}`}>
        <ForumSelect<string>
          ariaLabel={t('categories')}
          choices={[
            // Closed on all threads, it says that all threads are showing.
            {
              value: '',
              label: t('allThreads'),
              selectedLabel: t('showingAllThreads'),
              kind: 'all' as const,
            },
            // Each category, with its areas nested under it.
            ...categories.flatMap((cat) => [
              { value: cat.id, label: cat.name, kind: categoryKind(cat) },
              ...(cat.subcategories ?? []).map((area) => ({
                value: area.id,
                label: area.name,
                nested: true,
                // Closed, the area's name is in full with its category above.
                selectedContext: cat.name,
                kind: categoryKind(cat),
                toneClass: categoryToneClass(cat),
              })),
            ]),
          ]}
          value={category?.id ?? ''}
          onChange={(id) => {
            const area = categories
              .flatMap((cat) => cat.subcategories ?? [])
              .find((sub) => sub.id === id)
            // An area keeps the track and exercise, as its dropdown on a wide
            // screen does. A category resets them, as its card does.
            visitList(
              area
                ? { ...kept, category: area, track, exercise }
                : {
                    ...kept,
                    category: categories.find((cat) => cat.id === id) ?? null,
                  }
            )
          }}
        />
      </div>
      {/* On a phone, the selected category's track dropdown. */}
      {selectedTop && (
        <div className={styles.outside}>{filtersFor(selectedTop, false)}</div>
      )}
      <div data-testid="category-cards" className={styles.cards}>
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
                  categories dropdown instead (see above). */}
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
