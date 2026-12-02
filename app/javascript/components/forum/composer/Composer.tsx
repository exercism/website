import React, { useEffect, useRef, useState, type FormEvent } from 'react'
import { router } from '@inertiajs/react'
import type {
  DraftKey,
  ForumCategory,
  ForumDraft,
  ForumThreadRef,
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
import { reportError } from '@/utils/forum/report-error'
import { threadPath } from '@/utils/forum/urls'
import { CategorySelect } from './CategorySelect'
import { MarkdownEditor } from './MarkdownEditor'
import { MarkdownPreview } from './MarkdownPreview'
import { TagInput } from './TagInput'
import styles from './Composer.module.css'

export type ComposerTarget =
  | {
      kind: 'new-thread'
      categories: ForumCategory[]
      tagSuggestions: string[]
      initialCategoryId?: number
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
}

type ComposerData = Required<{
  [K in keyof ForumDraft]: Exclude<ForumDraft[K], undefined>
}>

const PUBLISH_FAILED =
  "We couldn't publish your post. Your draft is saved, so please try again."

/**
 * The editor for new threads, replies and edits. The same component is used in
 * the docked reply composer, the full-screen modals and the standalone pages.
 */
export function Composer({
  target,
  draft: savedDraft = null,
  quote,
  variant = 'modal',
  onClose,
  onPublished,
}: ComposerProps) {
  const [data, setData] = useState<ComposerData>(() =>
    initialData(target, savedDraft)
  )
  const [processing, setProcessing] = useState(false)
  const [showPreview, setShowPreview] = useState(false)
  const [problem, setProblem] = useState<string | null>(null)
  const draft = useDraft(draftKeyFor(target))
  const threadPage = useThreadPageUpdates()

  const {
    title,
    category_id: categoryId,
    tag_names: tags,
    content_markdown: content,
  } = data
  const setField = <K extends keyof ComposerData>(
    field: K,
    value: ComposerData[K]
  ) => setData((current) => ({ ...current, [field]: value }))
  const setContent = (update: (current: string) => string) =>
    setData((current) => ({
      ...current,
      content_markdown: update(current.content_markdown),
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

  // Pressing Reply on another post while the dock is open moves the reply to
  // that post. If the text is still only the old @mention, the mention follows.
  const replyToHandle =
    target.kind === 'reply' ? target.replyTo?.handle : undefined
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
      if (error instanceof ForumRequestError) {
        setProblem(error.message)
      } else {
        reportError(error)
        setProblem(PUBLISH_FAILED)
      }
      return
    }
    setProcessing(false)
    draft.discard()
    onPublished?.()
  }

  const error = problem

  return (
    <form
      className={`${styles.composer} ${
        variant === 'modal' ? '' : styles[variant]
      }`}
      onSubmit={handleSubmit}
    >
      <header className={styles.header}>
        <div className={styles.heading}>
          <h1 className={styles.title}>{headingFor(target)}</h1>
          {target.kind !== 'new-thread' && (
            <p className={styles.subtitle}>{target.thread.title}</p>
          )}
        </div>
        <div className={styles.headerActions}>
          <DraftIndicator status={draft.status} />
          <button type="button" className="btn-default btn-s" onClick={onClose}>
            {target.kind === 'edit' ? 'Cancel' : 'Close'}
          </button>
          <button
            type="submit"
            className="btn-primary btn-s"
            disabled={processing}
          >
            {submitButtonLabel(target, processing)}
          </button>
        </div>
      </header>

      {error && (
        <p className={styles.error} role="alert">
          {error}
        </p>
      )}

      {target.kind === 'new-thread' && (
        <div className={styles.fields}>
          <div className={styles.titleField}>
            <label htmlFor="composer-title" className={styles.label}>
              Title
            </label>
            <input
              id="composer-title"
              value={title ?? ''}
              maxLength={255}
              placeholder="What's your thread about?"
              autoFocus
              onChange={(event) => setField('title', event.target.value)}
            />
          </div>
          <div>
            <label htmlFor="composer-category" className={styles.label}>
              Category
            </label>
            <CategorySelect
              categories={target.categories}
              value={categoryId}
              onChange={(id) => setField('category_id', id)}
            />
          </div>
          <div>
            <label htmlFor="composer-tags" className={styles.label}>
              Tags
            </label>
            <TagInput
              value={tags}
              suggestions={target.tagSuggestions}
              onChange={(names) => setField('tag_names', names)}
            />
          </div>
        </div>
      )}

      <div className={styles.previewToggle} role="tablist">
        <button
          type="button"
          role="tab"
          aria-selected={!showPreview}
          className={!showPreview ? styles.activeToggle : ''}
          onClick={() => setShowPreview(false)}
        >
          Write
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
        className={`${styles.panes} ${showPreview ? styles.showPreview : ''}`}
      >
        <div className={styles.editorPane}>
          <MarkdownEditor
            value={content}
            autoFocus={target.kind !== 'new-thread'}
            placeholder="Write in markdown. Paste or drop images to upload them, and type @ to mention someone."
            onChange={(value) => setField('content_markdown', value)}
            onSubmit={() => handleSubmit()}
          />
        </div>
        <div className={styles.previewPane}>
          <MarkdownPreview markdown={content} />
        </div>
      </div>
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
      }`}
      aria-live="polite"
    >
      {labels[status]}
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

function headingFor(target: ComposerTarget): string {
  switch (target.kind) {
    case 'new-thread':
      return 'New thread'
    case 'reply':
      return target.replyTo ? `Reply to ${target.replyTo.handle}` : 'Reply'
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
      category_id: draft.category_id ?? null,
      tag_names: draft.tag_names ?? [],
      content_markdown: draft.content_markdown ?? '',
    }
  }
  return {
    title: '',
    category_id:
      target.kind === 'new-thread' ? target.initialCategoryId ?? null : null,
    tag_names: [],
    content_markdown: initialContent(target),
  }
}

function initialContent(target: ComposerTarget): string {
  switch (target.kind) {
    case 'new-thread':
      return ''
    case 'reply':
      return target.replyTo ? replyMention(target.replyTo.handle) : ''
    case 'edit':
      return target.initialMarkdown
  }
}

function validate(
  target: ComposerTarget,
  { title, category_id, content_markdown }: ComposerData
): string | null {
  if (target.kind === 'new-thread') {
    if ((title ?? '').trim().length < 5) {
      return 'Give your thread a title of at least 5 characters.'
    }
    if (category_id === null) {
      return 'Choose a category for your thread.'
    }
  }
  if (content_markdown.trim() === '') {
    return 'Write something before posting.'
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
  const { content_markdown } = data
  switch (target.kind) {
    case 'new-thread': {
      const { thread } = await createThread({
        title: (data.title ?? '').trim(),
        category_id: data.category_id,
        tag_names: data.tag_names,
        content_markdown,
      })
      router.visit(threadPath(thread))
      return
    }
    case 'reply':
      threadPage.postAdded(
        await createPost(
          target.thread.id,
          content_markdown,
          target.replyTo?.id ?? null
        )
      )
      return
    case 'edit':
      threadPage.postChanged(
        (await updatePost(target.post.id, content_markdown)).post
      )
      return
  }
}
