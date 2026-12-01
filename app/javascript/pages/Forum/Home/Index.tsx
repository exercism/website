import React from 'react'
import { CategorySidebar } from '@/components/forum/categories/CategorySidebar'
import { Pagination } from '@/components/forum/common/Pagination'
import { ForumColumns } from '@/components/forum/layout/ForumColumns'
import { ForumHead } from '@/components/forum/layout/ForumHead'
import { forumLayout } from '@/components/forum/layout/ForumLayout'
import { PageHeading } from '@/components/forum/layout/PageHeading'
import { PopularTags } from '@/components/forum/tags/PopularTags'
import { ThreadList } from '@/components/forum/threads/ThreadList'
import { ThreadListTabs } from '@/components/forum/threads/ThreadListTabs'
import type {
  HomeIndexProps,
  PersonalThreadFilter,
} from '@/components/forum/types'
import { THREAD_LIST_PROPS } from '@/utils/forum/partial-reloads'
import { forumPath, withPage } from '@/utils/forum/urls'

const DESCRIPTION =
  "Ask questions, share what you're learning and talk with the Exercism community."

const EMPTY_MESSAGES: Record<PersonalThreadFilter, string> = {
  unread:
    "You're all caught up. There are no unread posts in threads you've read.",
  new: 'There are no new threads since your last visit.',
}

export default function Index({
  threads,
  thread_states,
  categories,
  tags,
  order,
  filter,
}: HomeIndexProps) {
  return (
    <>
      <ForumHead title="Forum" description={DESCRIPTION} />
      <ForumColumns
        sidebar={
          <>
            <CategorySidebar categories={categories} />
            <PopularTags tags={tags} />
          </>
        }
      >
        <PageHeading title="Exercism Forum" description={DESCRIPTION} />
        <ThreadListTabs
          basePath={forumPath()}
          active={filter ?? order}
          includePersonal
        />
        <ThreadList
          threads={threads.results}
          states={thread_states}
          emptyMessage={filter ? EMPTY_MESSAGES[filter] : undefined}
        />
        <Pagination
          meta={threads.meta}
          hrefFor={(page) => withPage(basePath(order, filter), page)}
          only={THREAD_LIST_PROPS}
        />
      </ForumColumns>
    </>
  )
}

function basePath(
  order: HomeIndexProps['order'],
  filter: HomeIndexProps['filter']
): string {
  if (filter) {
    return `${forumPath()}?filter=${filter}`
  }
  return order === 'top' ? `${forumPath()}?order=top` : forumPath()
}

Index.layout = forumLayout
