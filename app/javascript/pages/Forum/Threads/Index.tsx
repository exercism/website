import React from 'react'
import { Pagination } from '@/components/forum/common/Pagination'
import { forumLayout } from '@/components/forum/layout/ForumLayout'
import { ForumColumns } from '@/components/forum/layout/ForumColumns'
import { NewThreadLink } from '@/components/forum/layout/NewThreadLink'
import { MineFilter } from '@/components/forum/threads/MineFilter'
import { ThreadFilters } from '@/components/forum/threads/ThreadFilters'
import { ThreadList } from '@/components/forum/threads/ThreadList'
import {
  ThreadListTabs,
  type ThreadListTab,
} from '@/components/forum/threads/ThreadListTabs'
import type {
  ForumCategory,
  ForumTrack,
  PersonalThreadFilter,
  ThreadsIndexProps,
} from '@/components/forum/types'
import { useViewer } from '@/hooks/forum/use-viewer'
import { THREAD_LIST_PROPS } from '@/utils/forum/partial-reloads'
import { threadListPath } from '@/utils/forum/urls'
import { PageHead } from '@/inertia/PageHead'
import styles from './Index.module.css'

const EMPTY_MESSAGES: Record<PersonalThreadFilter, string> = {
  unread:
    "You're all caught up. There are no unread posts in threads you've read.",
  new: 'There are no new threads since your last visit.',
}

export default function Index({
  threads,
  threadStates,
  counts,
  category,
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
  const canStartThread =
    !category?.isModeratorsOnlyThreads || viewer?.isModerator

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
          />
        }
      >
        <section className={styles.panel}>
          <div className={styles.head}>
            <h1 className={styles.heading}>
              {headingFor(category, categories, track, trackList)} (
              {threads.meta.totalCount})
            </h1>
            <ThreadListTabs
              active={filter ?? order}
              includePersonal={viewer !== null}
              hrefFor={(tab) => tabPath(tab, current)}
            />
            {canStartThread && (
              <NewThreadLink
                categoryId={category?.id}
                trackSlug={track && track !== 'general' ? track : undefined}
              />
            )}
          </div>
          {viewer && (
            <MineFilter
              selected={mine}
              hrefFor={(selected) =>
                threadListPath({ ...current, mine: selected })
              }
            />
          )}
          <ThreadList
            threads={threads.results}
            states={threadStates}
            emptyMessage={
              filter
                ? EMPTY_MESSAGES[filter]
                : 'No threads match these filters.'
            }
          />
        </section>
        <Pagination
          meta={threads.meta}
          hrefFor={(page) => threadListPath({ ...current, page })}
          only={THREAD_LIST_PROPS}
        />
      </ForumColumns>
    </>
  )
}

// Sorting and the personal lists replace each other.
function tabPath(
  tab: ThreadListTab,
  current: Pick<ThreadsIndexProps, 'category' | 'track' | 'mine'>
): string {
  if (tab === 'unread' || tab === 'new') {
    return threadListPath({ ...current, filter: tab })
  }
  return threadListPath({ ...current, order: tab })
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
