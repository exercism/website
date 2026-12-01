import React from 'react'
import { CategorySidebar } from '@/components/forum/categories/CategorySidebar'
import { Pagination } from '@/components/forum/common/Pagination'
import { Breadcrumbs } from '@/components/forum/layout/Breadcrumbs'
import { ForumColumns } from '@/components/forum/layout/ForumColumns'
import { ForumHead } from '@/components/forum/layout/ForumHead'
import { forumLayout } from '@/components/forum/layout/ForumLayout'
import { PageHeading } from '@/components/forum/layout/PageHeading'
import { PopularTags } from '@/components/forum/tags/PopularTags'
import { ThreadList } from '@/components/forum/threads/ThreadList'
import { ThreadListTabs } from '@/components/forum/threads/ThreadListTabs'
import type { TagsShowProps } from '@/components/forum/types'
import { THREAD_LIST_PROPS } from '@/utils/forum/partial-reloads'
import { forumPath, tagPath, withPage } from '@/utils/forum/urls'

export default function Show({
  threads,
  thread_states,
  tag,
  categories,
  tags,
  order,
}: TagsShowProps) {
  const path = tagPath(tag)
  const basePath = order === 'top' ? `${path}?order=top` : path

  return (
    <>
      <ForumHead title={`Threads tagged ${tag}`} />
      <ForumColumns
        sidebar={
          <>
            <CategorySidebar categories={categories} />
            <PopularTags tags={tags} />
          </>
        }
      >
        <Breadcrumbs crumbs={[{ label: 'Forum', href: forumPath() }]} />
        <PageHeading title={`#${tag}`} description={`Threads tagged ${tag}.`} />
        <ThreadListTabs basePath={path} active={order} />
        <ThreadList
          threads={threads.results}
          states={thread_states}
          emptyMessage="There are no threads with this tag yet."
        />
        <Pagination
          meta={threads.meta}
          hrefFor={(page) => withPage(basePath, page)}
          only={THREAD_LIST_PROPS}
        />
      </ForumColumns>
    </>
  )
}

Show.layout = forumLayout
