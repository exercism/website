import React from 'react'
import { Head } from '@inertiajs/react'

interface ForumHeadProps {
  title: string
  description?: string | null
  canonicalPath?: string
  noIndex?: boolean
}

export function ForumHead({
  title,
  description,
  canonicalPath,
  noIndex = false,
}: ForumHeadProps) {
  return (
    <Head>
      <title>{`${title} | Exercism`}</title>
      {description && <meta name="description" content={description} />}
      {canonicalPath && <link rel="canonical" href={canonicalPath} />}
      {noIndex && <meta name="robots" content="noindex" />}
    </Head>
  )
}
