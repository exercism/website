import React from 'react'
import { Eyebrow } from '@/components/forum/common/Eyebrow'
import { Pagination } from '@/components/forum/common/Pagination'
import { forumLayout } from '@/components/forum/layout/ForumLayout'
import { ForumColumns } from '@/components/forum/layout/ForumColumns'
import { CategoryWatchToggle } from '@/components/forum/threads/CategoryWatchToggle'
import { EmptyThreads } from '@/components/forum/threads/EmptyThreads'
import { MineFilter } from '@/components/forum/threads/MineFilter'
import { ThreadFilters } from '@/components/forum/threads/ThreadFilters'
import { ThreadList } from '@/components/forum/threads/ThreadList'
import { ThreadListTabs } from '@/components/forum/threads/ThreadListTabs'
import type {
  ForumCategory,
  ForumTrack,
  ThreadsIndexProps,
} from '@/components/forum/types'
import { useSignedOutChoice } from '@/hooks/forum/use-signed-out-choice'
import { useViewer } from '@/hooks/forum/use-viewer'
import { THREAD_LIST_PROPS } from '@/utils/forum/partial-reloads'
import { threadListPath, threadListTabPath } from '@/utils/forum/urls'
import { PageHead } from '@/inertia/PageHead'
import styles from './Index.module.css'

export default function Index({
  threads,
  threadStates,
  counts,
  category,
  categoryViewerState,
  categories,
  tracks,
  track,
  mine,
  status,
  order,
  filter,
  meta,
}: ThreadsIndexProps) {
  const viewer = useViewer()
  const current = { category, track, mine, status, order, filter }
  const trackList = category?.isTrackSpecific ? tracks : []
  // What a signed-out visitor chose of the lists that need an account.
  const [choice, setChoice] = useSignedOutChoice()
  const needsSignIn =
    !viewer && (choice.filter !== null || choice.mine.length > 0)
  const shown = viewer ? { filter, mine } : choice
  const parent = category?.parentId
    ? categories.find((c) => c.id === category.parentId) ?? null
    : null

  return (
    <>
      <PageHead meta={meta} />
      <ForumColumns
        side="start"
        sidebar={
          <ThreadFilters
            categories={categories}
            category={category}
            counts={counts}
            tracks={tracks}
            track={track}
            mine={mine}
            status={status}
            order={order}
            filter={filter}
            selectedExtra={
              category && (
                <CategoryWatchToggle
                  key={category.id}
                  category={category}
                  parent={parent}
                  viewerState={categoryViewerState}
                />
              )
            }
          />
        }
      >
        <div className={styles.top}>
          <div className={styles.heading}>
            <Eyebrow>Exercism Forum</Eyebrow>
            <h1>{headingFor(category, categories, track, trackList)}</h1>
          </div>
          <div className={styles.tools}>
            <ThreadListTabs
              active={shown.filter ?? order}
              hrefFor={(tab) => threadListTabPath(tab, current)}
              onPersonalTab={
                viewer
                  ? undefined
                  : (tab) => setChoice({ ...choice, filter: tab })
              }
            />
            <MineFilter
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
        <section className={styles.panel}>
          <ThreadList
            threads={needsSignIn ? [] : threads.results}
            states={threadStates}
            showCategory={category === null}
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

// "Building Exercism › Website › Ruby", for the list as filtered.
function headingFor(
  category: ForumCategory | null,
  categories: ForumCategory[],
  track: string | null,
  tracks: ForumTrack[]
): string {
  const parent = category?.parentId
    ? categories.find((c) => c.id === category.parentId)
    : null
  const parts = [parent?.name, category?.name ?? 'All threads']
  if (track) {
    parts.push(
      track === 'general'
        ? 'General'
        : tracks.find((t) => t.slug === track)?.title ?? track
    )
  }
  return parts.filter(Boolean).join(' › ')
}

Index.layout = forumLayout
