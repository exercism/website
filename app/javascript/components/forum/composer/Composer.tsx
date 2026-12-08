import React, { useEffect, useRef, useState, type FormEvent } from 'react'
import { router } from '@inertiajs/react'
import type {
  DraftKey,
  ForumCategory,
  ForumDraft,
  ForumThreadRef,
  ForumTrackOption,
  ReplyTo,
} from '@/components/forum/types'
import { useDraft, type DraftStatus } from '@/hooks/forum/use-draft'
import {
  useThreadPageUpdates,
  type ThreadPageUpdates,
} from '@/hooks/forum/thread-page-updates'
import type { DockQuote } from '@/hooks/forum/use-reply-dock'
import {
  addQuote,
  replyMention,
  swapReplyMention,
} from '@/utils/forum/markdown-editing'
import {
  createPost,
  createThread,
  ForumRequestError,
  updatePost,
} from '@/utils/forum/api'
import {
  loadReplyLayout,
  saveReplyLayout,
  type ReplyLayout,
} from '@/utils/forum/reply-layout'
import { LoggedOutError } from '@/utils/forum/errors'
import { reportError } from '@/utils/forum/report-error'
import { threadPath } from '@/utils/forum/urls'
import { userOrDeleted } from '@/utils/forum/users'
import { CategorySelect } from './CategorySelect'
import { MarkdownEditor } from './MarkdownEditor'
import { MarkdownPreview } from './MarkdownPreview'
import { ExerciseSelect } from './ExerciseSelect'
import { TrackPicker } from '../common/TrackPicker'
import { CheckIcon, CloseIcon } from '../icons'
import fields from '../common/Fields.module.css'
import styles from './Composer.module.css'

const PLACEHOLDER =
  'Write in markdown. Paste or drop images to upload them, and type @ to mention someone.'
const MARKDOWN_GUIDE = '/docs/mentoring/markdown'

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

interface ComposerProps {
  target: ComposerTarget
  draft?: ForumDraft | null
  // A quote to add to the text. Each new quote (by id) is added once.
  quote?: DockQuote | null
  // Docked fills the reply dock, with a compact header. Standalone is the
  // composer as its own page.
  variant?: 'modal' | 'docked' | 'standalone'
  // Closing keeps the draft, so the user can come back to it.
  onClose: () => void
  onPublished?: () => void
  // Told whether the post being edited has changes.
  onUnsavedEdit?: (hasUnsavedEdit: boolean) => void
}

type ComposerData = Required<{
  [K in keyof ForumDraft]: Exclude<ForumDraft[K], undefined>
}>

const PUBLISH_FAILED =
  "We couldn't publish your post. It's still here, so please try again."
const SAVE_FAILED =
  "We couldn't save your changes. They're still here, so please try again."
const LOGGED_OUT =
  "You've been logged out. Copy your post, then log in and try again."
// The server's limit.
const MAX_LENGTH = 100_000

// What stops the post being sent, and the field to fix, which is marked in red.
interface Problem {
  message: string
  field?: 'title' | 'categoryId' | 'contentMarkdown'
}

/**
 * The editor for new threads, replies and edits. The same component is used in
 * the dock (replies and edits), the new-thread modal and the standalone pages.
 */
export function Composer({
  target,
  draft: savedDraft = null,
  quote,
  variant = 'modal',
  onClose,
  onPublished,
  onUnsavedEdit,
}: ComposerProps) {
  const [data, setData] = useState<ComposerData>(() =>
    initialData(target, savedDraft)
  )
  const [processing, setProcessing] = useState(false)
  const [showPreview, setShowPreview] = useState(false)
  // The dock's.
  const [layout, setLayout] = useState<ReplyLayout>('split')
  useEffect(() => setLayout(loadReplyLayout()), [])
  const [problem, setProblem] = useState<Problem | null>(null)
  const draft = useDraft(draftKeyFor(target))
  const threadPage = useThreadPageUpdates()

  const {
    title,
    categoryId: categoryId,
    trackSlug,
    exerciseSlug,
    contentMarkdown: content,
  } = data
  const setField = <K extends keyof ComposerData>(
    field: K,
    value: ComposerData[K]
  ) => {
    setData((current) => ({ ...current, [field]: value }))
    // Changing the marked field clears the mark.
    setProblem((current) => (current?.field === field ? null : current))
  }
  const setContent = (update: (current: string) => string) =>
    setData((current) => ({
      ...current,
      contentMarkdown: update(current.contentMarkdown),
    }))

  // Quotes arrive from the thread page's Quote button while the dock is open.
  const addedQuoteId = useRef<number | null>(null)
  useEffect(() => {
    if (!quote || addedQuoteId.current === quote.id) {
      return
    }
    addedQuoteId.current = quote.id
    setContent((current) => addQuote(current, quote.markdown, quote.handle))
    // eslint-disable-next-line react-hooks/exhaustive-deps
  }, [quote])

  const hasUnsavedEdit =
    target.kind === 'edit' && content !== target.initialMarkdown
  useEffect(() => {
    onUnsavedEdit?.(hasUnsavedEdit)
    // onUnsavedEdit is a new function on every render.
    // eslint-disable-next-line react-hooks/exhaustive-deps
  }, [hasUnsavedEdit])

  // Pressing Reply on another post while the dock is open moves the reply to
  // that post. If the text is still only the old @mention, the mention follows.
  const replyToHandle =
    target.kind === 'reply' ? replyHandle(target) : undefined
  const previousReplyToHandle = useRef(replyToHandle)
  useEffect(() => {
    if (previousReplyToHandle.current === replyToHandle) {
      return
    }
    const previous = previousReplyToHandle.current
    previousReplyToHandle.current = replyToHandle
    setContent((current) => swapReplyMention(current, previous, replyToHandle))
    // eslint-disable-next-line react-hooks/exhaustive-deps
  }, [replyToHandle])

  // Any change to what the composer opened with (typing, a quote,
  // an upload) is saved to the draft.
  const lastContent = useRef(JSON.stringify(data))
  const serialized = JSON.stringify(data)
  useEffect(() => {
    if (serialized !== lastContent.current) {
      lastContent.current = serialized
      draft.update(data)
    }
    // draft.update is a new function on every render. The fields are what matter.
    // eslint-disable-next-line react-hooks/exhaustive-deps
  }, [serialized])

  const handleSubmit = async (event?: FormEvent) => {
    event?.preventDefault()
    if (processing) {
      return
    }
    const invalid = validate(target, data)
    setProblem(invalid)
    if (invalid) {
      return
    }

    setProcessing(true)
    draft.hold()
    try {
      await publish(target, data, threadPage)
    } catch (error) {
      // The draft is kept, so the user can try again.
      setProcessing(false)
      draft.release()
      if (error instanceof LoggedOutError) {
        setProblem({ message: LOGGED_OUT })
      } else if (error instanceof ForumRequestError) {
        setProblem({ message: error.message })
      } else {
        reportError(error)
        setProblem({
          message: target.kind === 'edit' ? SAVE_FAILED : PUBLISH_FAILED,
        })
      }
      return
    }
    setProcessing(false)
    draft.discard()
    onPublished?.()
  }

  const isInvalid = (field: Problem['field']) =>
    problem?.field === field || undefined
  // The reply page has its buttons in the header. The modal has an X there, and
  // the button at the bottom. The dock has its buttons at the bottom, with Cancel
  // in place of the X. Closing keeps the draft.
  const isPage = variant === 'standalone'
  const isDock = variant === 'docked'
  const submitButton = (
    <button
      type="submit"
      className={`btn-primary ${isDock ? 'btn-xs' : 'btn-s'}`}
      disabled={processing}
    >
      {submitButtonLabel(target, processing)}
    </button>
  )

  return (
    <form
      className={`${styles.composer} ${styles[variant]}`}
      onSubmit={handleSubmit}
    >
      <header className={styles.header}>
        <div className={styles.heading}>
          <h1 className={styles.title}>{headingFor(target)}</h1>
        </div>
        <div className={styles.headerActions}>
          <DraftIndicator status={draft.status} />
          {isPage && (
            <button
              type="button"
              className="btn-default btn-s"
              onClick={onClose}
            >
              Close
            </button>
          )}
          {isPage && submitButton}
          {!isPage && !isDock && (
            <button
              type="button"
              className={styles.closeIcon}
              title="Close"
              aria-label="Close"
              onClick={onClose}
            >
              <CloseIcon />
            </button>
          )}
        </div>
      </header>

      {problem && (
        <p className={styles.error} role="alert">
          {problem.message}
        </p>
      )}

      {target.kind === 'new-thread' && (
        <div className={`${styles.fields} ${fields.compact}`}>
          <div className={styles.titleField}>
            <label htmlFor="composer-title" className={styles.label}>
              Title
            </label>
            <input
              id="composer-title"
              aria-invalid={isInvalid('title')}
              value={title ?? ''}
              maxLength={255}
              placeholder="Add a descriptive title to give context"
              autoFocus
              onChange={(event) => setField('title', event.target.value)}
            />
          </div>
          <div data-invalid={isInvalid('categoryId')}>
            <div className={styles.label} aria-hidden="true">
              Category
            </div>
            <CategorySelect
              categories={target.categories}
              value={categoryId}
              onChange={(id) => setField('categoryId', id)}
            />
          </div>
          <div>
            <div className={styles.label} aria-hidden="true">
              Track (optional)
            </div>
            <TrackPicker
              ariaLabel="Track (optional)"
              generalLabel="No track"
              tracks={target.tracks}
              value={trackSlug}
              onChange={(slug) =>
                setData((current) => ({
                  ...current,
                  trackSlug: slug,
                  // An exercise belongs to one track.
                  exerciseSlug: null,
                }))
              }
            />
          </div>
          <div>
            <div className={styles.label} aria-hidden="true">
              Exercise (optional)
            </div>
            <ExerciseSelect
              ariaLabel="Exercise (optional)"
              trackSlug={trackSlug}
              value={exerciseSlug}
              onChange={(slug) => setField('exerciseSlug', slug)}
            />
          </div>
        </div>
      )}

      {isDock ? (
        <div
          className={styles.dockEditor}
          data-invalid={isInvalid('contentMarkdown')}
        >
          <MarkdownEditor
            value={content}
            autoFocus
            placeholder={PLACEHOLDER}
            onChange={(value) => setField('contentMarkdown', value)}
            onSubmit={() => handleSubmit()}
            preview={{
              layout,
              onLayout: (next) => {
                setLayout(next)
                saveReplyLayout(next)
                setShowPreview(false)
              },
              showPreview,
              onShowPreview: setShowPreview,
              content: <MarkdownPreview markdown={content} bare />,
            }}
          />
        </div>
      ) : (
        <>
          <div className={styles.previewToggle} role="tablist">
            <button
              type="button"
              role="tab"
              aria-selected={!showPreview}
              className={!showPreview ? styles.activeToggle : ''}
              onClick={() => setShowPreview(false)}
            >
              Markdown
            </button>
            <button
              type="button"
              role="tab"
              aria-selected={showPreview}
              className={showPreview ? styles.activeToggle : ''}
              onClick={() => setShowPreview(true)}
            >
              Preview
            </button>
          </div>

          <div
            className={`${styles.panes} ${
              showPreview ? styles.showPreview : ''
            }`}
          >
            <div
              className={styles.editorPane}
              data-invalid={isInvalid('contentMarkdown')}
            >
              <p className={styles.paneLabel}>Markdown</p>
              <MarkdownEditor
                value={content}
                autoFocus={target.kind !== 'new-thread'}
                placeholder={PLACEHOLDER}
                onChange={(value) => setField('contentMarkdown', value)}
                onSubmit={() => handleSubmit()}
              />
            </div>
            <div className={styles.previewPane}>
              <p className={styles.paneLabel}>Preview</p>
              <MarkdownPreview markdown={content} />
            </div>
          </div>
        </>
      )}
      {isDock && (
        <footer className={styles.footer}>
          <p className={styles.hint}>
            Formatting uses Markdown.{' '}
            <a href={MARKDOWN_GUIDE} target="_blank" rel="noreferrer">
              See the guide
            </a>
          </p>
          <button
            type="button"
            className="btn-default btn-xs"
            onClick={onClose}
          >
            Cancel
          </button>
          {submitButton}
        </footer>
      )}
      {!isPage && !isDock && (
        <footer className={styles.footer}>{submitButton}</footer>
      )}
    </form>
  )
}

function DraftIndicator({ status }: { status: DraftStatus }) {
  const labels: Record<DraftStatus, string> = {
    idle: '',
    saving: 'Saving draft…',
    saved: 'Draft saved',
    error: 'Draft not saved',
  }
  if (labels[status] === '') {
    return null
  }
  return (
    <span
      className={`${styles.draftStatus} ${
        status === 'error' ? styles.draftError : ''
      } ${status === 'saved' ? styles.draftSaved : ''}`}
      aria-live="polite"
    >
      {status === 'saved' && <CheckIcon className={styles.draftTick} />}
      <span key={status} className={styles.draftText}>
        {labels[status]}
      </span>
    </span>
  )
}

function draftKeyFor(target: ComposerTarget): DraftKey | null {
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
function replyHandle({
  thread,
  replyTo,
}: Extract<ComposerTarget, { kind: 'reply' }>): string | undefined {
  return replyTo?.handle ?? thread.author?.handle
}

function headingFor(target: ComposerTarget): string {
  switch (target.kind) {
    case 'new-thread':
      return 'New thread'
    case 'reply':
      return `Reply to ${replyHandle(target) ?? userOrDeleted(null).handle}`
    case 'edit':
      return `Edit post #${target.post.number}`
  }
}

function submitButtonLabel(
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

function initialData(
  target: ComposerTarget,
  draft: ForumDraft | null
): ComposerData {
  if (draft) {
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

function validate(
  target: ComposerTarget,
  { title, categoryId, contentMarkdown }: ComposerData
): Problem | null {
  if (target.kind === 'new-thread') {
    if ((title ?? '').trim().length < 5) {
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
  // Counted in characters, as the server does. An emoji's length is 2.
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
async function publish(
  target: ComposerTarget,
  data: ComposerData,
  threadPage: ThreadPageUpdates
): Promise<void> {
  const { contentMarkdown } = data
  switch (target.kind) {
    case 'new-thread': {
      const { thread } = await createThread({
        title: (data.title ?? '').trim(),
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
