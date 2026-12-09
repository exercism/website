import React from 'react'
import { ForumLayout } from '@/components/forum/layout/ForumLayout'
import { UnwatchView } from '@/components/forum/unwatch/UnwatchView'
import type { UnwatchesShowProps } from '@/components/forum/types'
import { PageHead } from '@/inertia/PageHead'

// The page that a forum email's Unwatch link opens. It works without signing
// in. Opening it changes nothing, so a mail scanner that follows the link
// changes nothing either.
export default function Show({
  unwatch,
  preferencesUrl,
  meta,
}: UnwatchesShowProps) {
  return (
    <>
      <PageHead meta={meta} />
      <UnwatchView unwatch={unwatch} preferencesUrl={preferencesUrl} />
    </>
  )
}

Show.layout = ForumLayout
