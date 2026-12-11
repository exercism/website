import React from 'react'
import { useAppTranslation } from '@/i18n/useAppTranslation'
import { PageHead, type PageMeta } from '@/inertia/PageHead'
import { ModerationLayout } from '@/components/moderation/ModerationLayout'
import { PostCard } from '@/components/moderation/PostCard'
import { Queue } from '@/components/moderation/Queue'
import type { PostToCheck } from '@/components/moderation/types'

type Props = { posts: PostToCheck[]; meta: PageMeta }

export default function Index({ posts, meta }: Props): JSX.Element {
  const { t } = useAppTranslation('pages/Moderation/ReviewPosts/Index.tsx')

  return (
    <>
      <PageHead meta={meta} />
      <h1>{t('heading')}</h1>
      <p className="intro">{t('intro')}</p>

      <Queue items={posts} itemKey={(post) => post.id} noun="post">
        {(post) => <PostCard post={post} />}
      </Queue>
    </>
  )
}

Index.layout = ModerationLayout
