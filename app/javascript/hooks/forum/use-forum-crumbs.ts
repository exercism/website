import { useEffect, useRef } from 'react'
import { usePage } from '@inertiajs/react'
import type {
  ForumCategoryRef,
  ForumThread,
  ForumThreadRef,
} from '@/components/forum/types'
import { forumPath, threadListPath, threadPath } from '@/utils/forum/urls'
import type { Crumb } from '@/components/forum/layout/Breadcrumbs'
import { useAppTranslation } from '@/i18n/useAppTranslation'

// The props the trail reads. Each page has some of them.
type CrumbProps = {
  thread?: ForumThread | ForumThreadRef
  // The track a thread list is filtered by.
  track?: string | null
}

/**
 * The trail above the page, from the forum's front page to the page above the
 * one being shown. Every crumb is a link. The page's own title is just below,
 * so the trail doesn't repeat it. The thread list doesn't show a trail.
 *
 * - A thread: Forum › category › area › track › exercise (or language). A thread about no
 *   track ends with General, if the reader came from a list filtered by
 *   General.
 * - A reply: Forum › thread
 * - Search and the new-thread page: Forum
 */
export function useForumCrumbs(): Crumb[] {
  const { t } = useAppTranslation('hooks/forum/use-forum-crumbs.ts')
  const { component, props } = usePage<CrumbProps>()
  const forum: Crumb = { label: t('forum'), href: forumPath() }

  // The layout stays mounted between pages, so this is still set on the thread
  // that the reader opens from the list.
  const cameFromGeneral = useRef(false)
  useEffect(() => {
    if (component !== 'Forum/Threads/Show') {
      cameFromGeneral.current =
        component === 'Forum/Threads/Index' && props.track === 'general'
    }
  }, [component, props.track])

  switch (component) {
    case 'Forum/Threads/Show':
      return [
        forum,
        ...threadCrumbs(
          props.thread as ForumThread,
          cameFromGeneral.current ? t('general') : null
        ),
      ]
    case 'Forum/Posts/New':
      return [
        forum,
        { label: props.thread!.title, href: threadPath(props.thread!) },
      ]
    default:
      return [forum]
  }
}

// Where a thread belongs: its category, the category's parent, and its track
// and exercise or its language.
// generalLabel is set when the trail should end with General.
function threadCrumbs(
  thread: ForumThread,
  generalLabel: string | null
): Crumb[] {
  const { category, track, exercise, locale, localeName } = thread
  const crumbs: Crumb[] = []
  const parent: ForumCategoryRef | null | undefined = category.parent
  if (parent) {
    crumbs.push({
      label: parent.name,
      href: threadListPath({ category: parent }),
    })
  }
  crumbs.push({ label: category.name, href: threadListPath({ category }) })
  if (category.isLocaleSpecific && locale) {
    crumbs.push({
      label: localeName ?? locale,
      href: threadListPath({ category, locale }),
    })
  }
  // Only a category about tracks has a list for each track.
  if (!category.isTrackSpecific) {
    return crumbs
  }
  if (track) {
    crumbs.push({
      label: track.title,
      href: threadListPath({ category, track: track.slug }),
    })
  } else if (generalLabel) {
    crumbs.push({
      label: generalLabel,
      href: threadListPath({ category, track: 'general' }),
    })
  }
  if (track && exercise) {
    crumbs.push({
      label: exercise.title,
      href: threadListPath({
        category,
        track: track.slug,
        exercise: exercise.slug,
      }),
    })
  }
  return crumbs
}
