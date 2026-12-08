import React from 'react'
import { ForumLayout } from '@/components/forum/layout/ForumLayout'
import { SearchView } from '@/components/forum/search/SearchView'
import type { SearchIndexProps } from '@/components/forum/types'
import { PageHead } from '@/inertia/PageHead'

export default function Index(props: SearchIndexProps) {
  const { meta } = props

  return (
    <>
      <PageHead meta={meta} />
      <SearchView {...props} />
    </>
  )
}

Index.layout = ForumLayout
