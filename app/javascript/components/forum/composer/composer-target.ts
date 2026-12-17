import { router } from '@inertiajs/react'
import i18n from '@/i18n/i18n'
import type {
  DraftKey,
  ForumCategory,
  ForumDraft,
  ForumThreadRef,
  ReplyTo,
} from '@/components/forum/types'
import type { ThreadPageUpdates } from '@/hooks/forum/thread-page-updates'
import {
  hasUploadPlaceholder,
  replyMention,
} from '@/utils/forum/markdown-editing'
import {
  createPost,
  createThread,
  ForumRequestError,
  updatePost,
} from '@/utils/forum/api'
import { LoggedOutError } from '@/utils/forum/errors'
import { reportError } from '@/utils/forum/report-error'
import { threadPath } from '@/utils/forum/urls'
import { pageLocale } from '@/utils/page-locale'

/*
 * What the composer writes (a new thread, a reply or an edit), and the rules
 * for each: what it starts with, what stops it being sent, and where it goes.
 */

export type ComposerTarget =
  | {
      kind: 'new-thread'
      categories: ForumCategory[]
      initialCategoryId?: string
      initialTrackSlug?: string | null
      initialExerciseSlug?: string | null
      initialLocale?: string | null
    }
  | { kind: 'reply'; thread: ForumThreadRef; replyTo?: ReplyTo }
  | {
      kind: 'edit'
      thread: ForumThreadRef
      post: { id: number; number: number }
      initialMarkdown: string
    }

// The fields the composer edits, which are also what its draft saves.
export interface ComposerData {
  title: string
  categoryId: string | null
  trackSlug: string | null
  exerciseSlug: string | null
  locale: string | null
  contentMarkdown: string
}

// The server's limit.
const MAX_LENGTH = 100_000

// What stops the post being sent, and the field to fix, which is marked in red.
export interface Problem {
  message: string
  field?: 'title' | 'categoryId' | 'contentMarkdown'
}

export function draftKeyFor(target: ComposerTarget): DraftKey | null {
  switch (target.kind) {
    case 'new-thread':
      return 'new-thread'
    case 'reply':
      return `reply-${target.thread.id}`
    case 'edit':
      return null
  }
}

// The author of the post a reply answers. A reply to the thread names no one.
export function replyHandle({
  replyTo,
}: Extract<ComposerTarget, { kind: 'reply' }>): string | undefined {
  return replyTo?.handle
}

export function headingFor(target: ComposerTarget): string {
  switch (target.kind) {
    case 'new-thread':
      return i18n.t(
        'components/forum/composer/composer-target.ts:heading.newThread'
      )
    case 'reply':
      return target.replyTo
        ? i18n.t('components/forum/composer/composer-target.ts:heading.reply', {
            handle: target.replyTo.handle,
          })
        : i18n.t(
            'components/forum/composer/composer-target.ts:heading.replyToThread'
          )
    case 'edit':
      return i18n.t(
        'components/forum/composer/composer-target.ts:heading.edit',
        {
          number: target.post.number,
        }
      )
  }
}

export function submitButtonLabel(
  target: ComposerTarget,
  submitting: boolean
): string {
  if (submitting) {
    return target.kind === 'edit'
      ? i18n.t('components/forum/composer/composer-target.ts:submit.saving')
      : i18n.t('components/forum/composer/composer-target.ts:submit.posting')
  }
  switch (target.kind) {
    case 'new-thread':
      return i18n.t(
        'components/forum/composer/composer-target.ts:submit.createThread'
      )
    case 'reply':
      return i18n.t(
        'components/forum/composer/composer-target.ts:submit.postReply'
      )
    case 'edit':
      return i18n.t(
        'components/forum/composer/composer-target.ts:submit.saveChanges'
      )
  }
}

export function initialData(
  target: ComposerTarget,
  draft: ForumDraft | null
): ComposerData {
  if (draft && !isEmptyDraft(draft)) {
    return {
      title: draft.title ?? '',
      categoryId: draft.categoryId ?? null,
      trackSlug: draft.trackSlug ?? null,
      exerciseSlug: draft.trackSlug ? draft.exerciseSlug ?? null : null,
      locale: draft.locale ?? null,
      contentMarkdown: draft.contentMarkdown ?? '',
    }
  }
  return {
    title: '',
    categoryId:
      target.kind === 'new-thread' ? target.initialCategoryId ?? null : null,
    trackSlug:
      target.kind === 'new-thread' ? target.initialTrackSlug ?? null : null,
    exerciseSlug:
      target.kind === 'new-thread' && target.initialTrackSlug
        ? target.initialExerciseSlug ?? null
        : null,
    locale: target.kind === 'new-thread' ? target.initialLocale ?? null : null,
    contentMarkdown: initialContent(target),
  }
}

// A draft with nothing in it, such as one saved after the text was deleted,
// gives way to what the link or the reply starts with.
function isEmptyDraft(draft: ForumDraft): boolean {
  return (
    (draft.title ?? '').trim() === '' &&
    (draft.contentMarkdown ?? '').trim() === '' &&
    !draft.categoryId &&
    !draft.trackSlug &&
    !draft.exerciseSlug &&
    !draft.locale
  )
}

function initialContent(target: ComposerTarget): string {
  switch (target.kind) {
    case 'new-thread':
      return ''
    case 'reply': {
      const handle = replyHandle(target)
      return handle ? replyMention(handle) : ''
    }
    case 'edit':
      return target.initialMarkdown
  }
}

export function validate(
  target: ComposerTarget,
  { title, categoryId, contentMarkdown }: ComposerData
): Problem | null {
  if (target.kind === 'new-thread') {
    if (title.trim().length < 5) {
      return {
        message: i18n.t(
          'components/forum/composer/composer-target.ts:problems.titleTooShort'
        ),
        field: 'title',
      }
    }
    if (categoryId === null) {
      return {
        message: i18n.t(
          'components/forum/composer/composer-target.ts:problems.noCategory'
        ),
        field: 'categoryId',
      }
    }
  }
  // A reply that is only the @mention it started with says nothing.
  const handle = target.kind === 'reply' ? replyHandle(target) : undefined
  const isOnlyMention =
    handle !== undefined && contentMarkdown.trim() === `@${handle}`
  if (contentMarkdown.trim() === '' || isOnlyMention) {
    return {
      message:
        target.kind === 'edit'
          ? i18n.t(
              'components/forum/composer/composer-target.ts:problems.emptyEdit'
            )
          : i18n.t(
              'components/forum/composer/composer-target.ts:problems.emptyPost'
            ),
      field: 'contentMarkdown',
    }
  }
  // The placeholder would be published in place of the image.
  if (hasUploadPlaceholder(contentMarkdown)) {
    return {
      message: i18n.t(
        'components/forum/composer/composer-target.ts:problems.stillUploading'
      ),
      field: 'contentMarkdown',
    }
  }
  // Counted in code points, as Ruby counts a string's length, so an emoji such
  // as 🎉 is one character (its .length in JavaScript is 2).
  if ([...contentMarkdown].length > MAX_LENGTH) {
    return {
      message: i18n.t(
        'components/forum/composer/composer-target.ts:problems.tooLong',
        { max: MAX_LENGTH.toLocaleString(pageLocale()) }
      ),
      field: 'contentMarkdown',
    }
  }
  return null
}

// Sends the post to the API and updates the page it was written on. A new
// thread is shown by visiting it.
export async function publish(
  target: ComposerTarget,
  data: ComposerData,
  threadPage: ThreadPageUpdates
): Promise<void> {
  const { contentMarkdown } = data
  switch (target.kind) {
    case 'new-thread': {
      // The track picker is hidden in a category without a track filter, so a
      // track chosen before switching to such a category stays out of it.
      const hasTrack = target.categories
        .flatMap((c) => [c, ...(c.subcategories ?? [])])
        .some((c) => c.id === data.categoryId && c.isTrackSpecific)
      const { thread } = await createThread({
        title: data.title.trim(),
        categoryId: data.categoryId,
        trackSlug: hasTrack ? data.trackSlug : null,
        exerciseSlug: hasTrack ? data.exerciseSlug : null,
        locale: data.locale,
        contentMarkdown,
      })
      router.visit(threadPath(thread))
      return
    }
    case 'reply':
      threadPage.postAdded(
        await createPost(
          target.thread.id,
          contentMarkdown,
          target.replyTo?.id ?? null
        )
      )
      return
    case 'edit':
      threadPage.postChanged(await updatePost(target.post.id, contentMarkdown))
      return
  }
}

// What to tell the user when the post couldn't be sent. Their text stays in
// the composer, so they can try again.
export function publishProblem(
  target: ComposerTarget,
  error: unknown
): Problem {
  if (error instanceof LoggedOutError) {
    return {
      message: i18n.t(
        'components/forum/composer/composer-target.ts:problems.loggedOut'
      ),
    }
  }
  if (error instanceof ForumRequestError) {
    return { message: error.message }
  }
  reportError(error)
  return {
    message:
      target.kind === 'edit'
        ? i18n.t(
            'components/forum/composer/composer-target.ts:problems.saveFailed'
          )
        : i18n.t(
            'components/forum/composer/composer-target.ts:problems.publishFailed'
          ),
  }
}
