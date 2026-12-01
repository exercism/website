import React from 'react'
import { CategorySidebar } from '@/components/forum/categories/CategorySidebar'
import { SubcategoryList } from '@/components/forum/categories/SubcategoryList'
import { Pagination } from '@/components/forum/common/Pagination'
import { Breadcrumbs } from '@/components/forum/layout/Breadcrumbs'
import { ForumColumns } from '@/components/forum/layout/ForumColumns'
import { ForumHead } from '@/components/forum/layout/ForumHead'
import { forumLayout } from '@/components/forum/layout/ForumLayout'
import { NewThreadLink } from '@/components/forum/layout/NewThreadLink'
import { PageHeading } from '@/components/forum/layout/PageHeading'
import { ThreadList } from '@/components/forum/threads/ThreadList'
import { ThreadListTabs } from '@/components/forum/threads/ThreadListTabs'
import type { CategoriesShowProps } from '@/components/forum/types'
import { THREAD_LIST_PROPS } from '@/utils/forum/partial-reloads'
import { categoryPath, forumPath, withPage } from '@/utils/forum/urls'

export default function Show({
  threads,
  thread_states,
  category,
  parent,
  categories,
  order,
}: CategoriesShowProps) {
  const path = categoryPath(category)
  const basePath = order === 'top' ? `${path}?order=top` : path
  const subcategories = category.subcategories ?? []

  const crumbs = [{ label: 'Forum', href: forumPath() }]
  if (parent) {
    crumbs.push({ label: parent.name, href: categoryPath(parent) })
  }

  return (
    <>
      <ForumHead title={category.name} description={category.description} />
      <ForumColumns
        sidebar={
          <CategorySidebar categories={categories} activePath={category.path} />
        }
      >
        <Breadcrumbs crumbs={crumbs} />
        <PageHeading
          title={category.name}
          description={category.description}
          actions={
            category.is_staff_only ? undefined : (
              <NewThreadLink categoryId={category.id} />
            )
          }
        />
        <SubcategoryList categories={subcategories} />
        <ThreadListTabs basePath={path} active={order} />
        <ThreadList
          threads={threads.results}
          states={thread_states}
          showCategory={subcategories.length > 0}
          emptyMessage="There are no threads in this category yet."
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
