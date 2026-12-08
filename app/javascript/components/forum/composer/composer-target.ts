import { router } from '@inertiajs/react'
import type {
  DraftKey,
  ForumCategory,
  ForumDraft,
  ForumThreadRef,
  ForumTrackOption,
  ReplyTo,
} from '@/components/forum/types'
import type { ThreadPageUpdates } from '@/hooks/forum/thread-page-updates'
import { replyMention } from '@/utils/forum/markdown-editing'
import {
  createPost,
  createThread,
  ForumRequestError,
  updatePost,
} from '@/utils/forum/api'
import { LoggedOutError } from '@/utils/forum/errors'
import { reportError } from '@/utils/forum/report-error'
import { threadPath } from '@/utils/forum/urls'
import { userOrDeleted } from '@/utils/forum/users'

/*
 * What the composer writes (a new thread, a reply or an edit), and the rules
 * for each: what it starts with, what stops it being sent, and where it goes.
 */

export type ComposerTarget =
  | {
      kind: 'new-thread'
      categories: ForumCategory[]
      tracks: ForumTrackOption[]
      initialCategoryId?: string
      initialTrackSlug?: string | null
      initialExerciseSlug?: string | null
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
  contentMarkdown: string
}

const PUBLISH_FAILED =
  "We couldn't publish your post. It's still here, so please try again."
const SAVE_FAILED =
  "We couldn't save your changes. They're still here, so please try again."
const LOGGED_OUT =
  "You've been logged out. Copy your post, then log in and try again."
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

// Who a reply is to: the author of the post it answers, or of the thread.
// Undefined if their account was deleted.
export function replyHandle({
  thread,
  replyTo,
}: Extract<ComposerTarget, { kind: 'reply' }>): string | undefined {
  return replyTo?.handle ?? thread.author?.handle
}

export function headingFor(target: ComposerTarget): string {
  switch (target.kind) {
    case 'new-thread':
      return 'New thread'
    case 'reply':
      return `Reply to ${replyHandle(target) ?? userOrDeleted(null).handle}`
    case 'edit':
      return `Edit post #${target.post.number}`
  }
}

export function submitButtonLabel(
  target: ComposerTarget,
  submitting: boolean
): string {
  if (submitting) {
    return target.kind === 'edit' ? 'Saving…' : 'Posting…'
  }
  switch (target.kind) {
    case 'new-thread':
      return 'Create thread'
    case 'reply':
      return 'Post reply'
    case 'edit':
      return 'Save changes'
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
      trackSlug: knownTrack(target, draft.trackSlug),
      exerciseSlug: knownTrack(target, draft.trackSlug)
        ? draft.exerciseSlug ?? null
        : null,
      contentMarkdown: draft.contentMarkdown ?? '',
    }
  }
  return {
    title: '',
    categoryId:
      target.kind === 'new-thread' ? target.initialCategoryId ?? null : null,
    trackSlug:
      target.kind === 'new-thread'
        ? knownTrack(target, target.initialTrackSlug)
        : null,
    exerciseSlug:
      target.kind === 'new-thread' &&
      knownTrack(target, target.initialTrackSlug)
        ? target.initialExerciseSlug ?? null
        : null,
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
    !draft.exerciseSlug
  )
}

// A track slug from a link or an old draft is only used if the track is one the
// composer offers.
function knownTrack(
  target: ComposerTarget,
  slug: string | null | undefined
): string | null {
  if (target.kind !== 'new-thread' || !slug) {
    return null
  }
  return target.tracks.some((track) => track.slug === slug) ? slug : null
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
        message: 'Give your thread a title of at least 5 characters.',
        field: 'title',
      }
    }
    if (categoryId === null) {
      return {
        message: 'Choose a category for your thread.',
        field: 'categoryId',
      }
    }
  }
  // A reply that is only the @mention it started with says nothing.
  const isOnlyMention =
    target.kind === 'reply' &&
    contentMarkdown.trim() === `@${replyHandle(target)}`
  if (contentMarkdown.trim() === '' || isOnlyMention) {
    return {
      message: `Write something before ${
        target.kind === 'edit' ? 'saving' : 'posting'
      }.`,
      field: 'contentMarkdown',
    }
  }
  // Counted in code points, as Ruby counts a string's length, so an emoji such
  // as 🎉 is one character (its .length in JavaScript is 2).
  if ([...contentMarkdown].length > MAX_LENGTH) {
    return {
      message: 'Your post is too long. The limit is 100,000 characters.',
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
      const { thread } = await createThread({
        title: data.title.trim(),
        categoryId: data.categoryId,
        trackSlug: data.trackSlug,
        exerciseSlug: data.exerciseSlug,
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
      threadPage.postChanged(
        (await updatePost(target.post.id, contentMarkdown)).post
      )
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
    return { message: LOGGED_OUT }
  }
  if (error instanceof ForumRequestError) {
    return { message: error.message }
  }
  reportError(error)
  return { message: target.kind === 'edit' ? SAVE_FAILED : PUBLISH_FAILED }
}
