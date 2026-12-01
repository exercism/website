import React from 'react'
import { ForumHead } from '@/components/forum/layout/ForumHead'
import { forumLayout } from '@/components/forum/layout/ForumLayout'
import { SearchView } from '@/components/forum/search/SearchView'
import type { SearchIndexProps } from '@/components/forum/types'

export default function Index(props: SearchIndexProps) {
  return (
    <>
      <ForumHead title="Search the forum" />
      <SearchView {...props} />
    </>
  )
}

Index.layout = forumLayout
