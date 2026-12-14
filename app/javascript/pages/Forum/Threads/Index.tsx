import React, { useEffect, useRef, useState } from 'react'
import { Pagination } from '@/components/forum/common/Pagination'
import { ForumLayout } from '@/components/forum/layout/ForumLayout'
import { ForumColumns } from '@/components/forum/layout/ForumColumns'
import { CategoryCards } from '@/components/forum/threads/CategoryCards'
import { PhoneSearch } from '@/components/forum/layout/ForumActions'
import { CategoryWatchToggle } from '@/components/forum/threads/CategoryWatchToggle'
import { EmptyThreads } from '@/components/forum/threads/EmptyThreads'
import { ThreadFilterMenu } from '@/components/forum/threads/ThreadFilterMenu'
import { ThreadList } from '@/components/forum/threads/ThreadList'
import { ThreadListChangedBar } from '@/components/forum/threads/ThreadListChangedBar'
import { ThreadListTabs } from '@/components/forum/threads/ThreadListTabs'
import type {
  ForumCategory,
  ForumExercise,
  ForumTrack,
  ThreadsIndexProps,
} from '@/components/forum/types'
import { useHeldThreads } from '@/hooks/forum/use-held-threads'
import { useRefreshOnReturn } from '@/hooks/forum/use-refresh-on-return'
import { useSignedOutChoice } from '@/hooks/forum/use-signed-out-choice'
import { useViewer } from '@/hooks/forum/use-viewer'
import { THREAD_LIST_PROPS } from '@/utils/forum/partial-reloads'
import { threadListPath, threadListTabPath } from '@/utils/forum/urls'
import { PageHead } from '@/inertia/PageHead'
import { useAppTranslation } from '@/i18n/useAppTranslation'
import styles from './Index.module.css'

export default function Index({
  threads,
  threadStates,
  counts,
  tabCounts,
  category,
  categoryViewerState,
  categories,
  track,
  selectedTrack,
  exercise,
  locale,
  mine,
  status,
  order,
  filter,
  meta,
}: ThreadsIndexProps) {
  const { t } = useAppTranslation('pages/Forum/Threads/Index.tsx')
  const viewer = useViewer()
  // Back from a thread shows what was read there.
  useRefreshOnReturn(['threadStates', 'counts', 'tabCounts'])
  const list = useHeldThreads(threads.results, threadStates)
  const listRef = useRef<HTMLElement>(null)
  // The rows that Show brought in or moved, which light up once.
  const [shownIds, setShownIds] = useState<number[]>([])
  // Cleared once the light has faded, so the next Show lights them up again.
  useEffect(() => {
    if (shownIds.length === 0) return
    const timer = setTimeout(() => setShownIds([]), 2000)
    return () => clearTimeout(timer)
  }, [shownIds])
  // The new threads are at the top, which can be off the screen. The browser
  // scrolls to follow a row that moves, so this waits for the next frame.
  const showChanges = () => {
    const isScrolledPast =
      (listRef.current?.getBoundingClientRect().top ?? 0) < 0
    setShownIds(list.changedIds)
    list.apply()
    if (isScrolledPast) {
      requestAnimationFrame(() =>
        listRef.current?.scrollIntoView({ block: 'start' })
      )
    }
  }
  const current = {
    category,
    track,
    exercise: exercise?.slug ?? null,
    locale,
    mine,
    status,
    order,
    filter,
  }
  // What a signed-out visitor chose of the lists that need an account.
  const [choice, setChoice] = useSignedOutChoice()
  const needsSignIn =
    !viewer && (choice.filter !== null || choice.mine.length > 0)
  const shown = viewer ? { filter, mine } : choice
  const parent = category?.parentId
    ? categories.find((c) => c.id === category.parentId) ?? null
    : null
  const heading = headingFor(
    category,
    parent,
    track,
    selectedTrack,
    exercise,
    locale,
    { allThreads: t('allThreads'), general: t('general') }
  )

  return (
    <>
      <PageHead meta={meta} />
      <ForumColumns
        side="start"
        sidebar={
          <CategoryCards
            categories={categories}
            category={category}
            counts={counts}
            track={track}
            selectedTrack={selectedTrack}
            exercise={exercise?.slug ?? null}
            locale={locale}
            mine={mine}
            status={status}
            order={order}
            filter={filter}
          />
        }
      >
        <div className={styles.top}>
          <div className={styles.title}>
            <h1 className={styles.heading}>{heading}</h1>
            {category && (
              <CategoryWatchToggle
                key={[category.id, track, exercise?.slug, locale].join('/')}
                name={heading}
                category={category}
                track={track}
                exercise={exercise?.slug ?? null}
                locale={locale}
                viewerState={categoryViewerState}
              />
            )}
          </div>
          <div className={styles.tools}>
            <ThreadListTabs
              active={shown.filter ?? order}
              counts={tabCounts}
              hrefFor={(tab) => threadListTabPath(tab, current)}
              onPersonalTab={
                viewer
                  ? undefined
                  : (tab) => setChoice({ ...choice, filter: tab })
              }
            />
            <ThreadFilterMenu
              selected={shown.mine}
              status={status}
              hrefFor={(selected, nextStatus) =>
                threadListPath({
                  ...current,
                  // A list of your own threads needs an account.
                  mine: viewer ? selected : [],
                  status: nextStatus,
                })
              }
              onChoose={
                viewer
                  ? undefined
                  : (selected) => setChoice({ ...choice, mine: selected })
              }
            />
          </div>
        </div>
        {/* On a phone the search is here, under the tabs. */}
        <PhoneSearch />
        <section ref={listRef} className={styles.panel}>
          <ThreadList
            threads={needsSignIn ? [] : list.threads}
            states={list.states}
            highlightedIds={shownIds}
            empty={
              <EmptyThreads
                {...shown}
                status={status}
                signInTo={
                  needsSignIn
                    ? threadListPath({ ...current, ...choice })
                    : undefined
                }
              />
            }
          />
        </section>
        {list.hasChanged && (
          <ThreadListChangedBar
            count={list.changedCount}
            onShow={showChanges}
          />
        )}
        {!needsSignIn && (
          <Pagination
            meta={threads.meta}
            hrefFor={(page) => threadListPath({ ...current, page })}
            only={THREAD_LIST_PROPS}
          />
        )}
      </ForumColumns>
    </>
  )
}

// "Bugs, problems and questions › Exercises & Content › Ruby › Bob", for the
// list as filtered, or "... › Translation › Deutsch (German)".
function headingFor(
  category: ForumCategory | null,
  parent: ForumCategory | null,
  track: string | null,
  selectedTrack: ForumTrack | null,
  exercise: ForumExercise | null,
  locale: string | null,
  labels: { allThreads: string; general: string }
): string {
  const parts = [parent?.name, category?.name ?? labels.allThreads]
  if (track) {
    parts.push(
      track === 'general' ? labels.general : selectedTrack?.title ?? track
    )
  }
  if (exercise) {
    parts.push(exercise.title)
  }
  if (locale) {
    parts.push(
      category?.locales?.find(({ code }) => code === locale)?.name ?? locale
    )
  }
  return parts.filter(Boolean).join(' › ')
}

Index.layout = ForumLayout
