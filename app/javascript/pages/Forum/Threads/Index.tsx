import React from 'react'
import { Pagination } from '@/components/forum/common/Pagination'
import { forumLayout } from '@/components/forum/layout/ForumLayout'
import { ForumActions } from '@/components/forum/layout/ForumActions'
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
  order,
  filter,
  meta,
}: ThreadsIndexProps) {
  const viewer = useViewer()
  const current = { category, track, mine, order, filter }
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
            hrefFor={(selected) =>
              threadListPath({ ...current, mine: selected })
            }
            onChoose={
              viewer
                ? undefined
                : (selected) => setChoice({ ...choice, mine: selected })
            }
          />
          <span className={styles.divider} aria-hidden="true" />
          <ForumActions className={styles.actions} />
        </div>
        <section className={styles.panel}>
          {/* The cards and tabs show this, so it is only for screen readers
              and search engines. */}
          <h1 className="sr-only">
            {headingFor(category, categories, track, trackList)}
          </h1>
          <ThreadList
            threads={needsSignIn ? [] : threads.results}
            states={threadStates}
            empty={
              <EmptyThreads
                {...shown}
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
