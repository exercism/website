import React, { useEffect, useRef, useState, type FormEvent } from 'react'
import { useForm, usePage } from '@inertiajs/react'
import type {
  DraftKey,
  ForumCategory,
  ForumDraft,
  ForumThreadRef,
  ReplyTo,
  ThreadsShowProps,
} from '@/components/forum/types'
import { useDraft, type DraftStatus } from '@/hooks/forum/use-draft'
import type { DockQuote } from '@/hooks/forum/use-reply-dock'
import {
  addQuote,
  replyMention,
  swapReplyMention,
} from '@/utils/forum/markdown-editing'
import { postPath, threadPostsPath, threadsPath } from '@/utils/forum/urls'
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
  const form = useForm<ComposerData>(() => initialData(target, savedDraft))
  const [showPreview, setShowPreview] = useState(false)
  const [problem, setProblem] = useState<string | null>(null)
  const draft = useDraft(draftKeyFor(target))
  const propsToReload = usePropsToReload(target)

  const {
    title,
    category_id: categoryId,
    tag_names: tags,
    content_markdown: content,
  } = form.data
  const setContent = (update: (current: string) => string) =>
    form.setData((data) => ({
      ...data,
      content_markdown: update(data.content_markdown),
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
  const lastContent = useRef(JSON.stringify(form.data))
  const serialized = JSON.stringify(form.data)
  useEffect(() => {
    if (serialized !== lastContent.current) {
      lastContent.current = serialized
      draft.update(form.data)
    }
    // draft.update is a new function on every render. The fields are what matter.
    // eslint-disable-next-line react-hooks/exhaustive-deps
  }, [serialized])

  const handleSubmit = (event?: FormEvent) => {
    event?.preventDefault()
    if (form.processing) {
      return
    }
    const invalid = validate(target, form.data)
    setProblem(invalid)
    if (invalid) {
      return
    }

    const handleFailure = () => {
      setProblem(PUBLISH_FAILED)
      draft.release()
      return false
    }

    draft.hold()
    const { method, url, data } = submissionFor(target, form.data)
    form.transform(() => data)
    form.submit(method, url, {
      preserveScroll: target.kind !== 'new-thread',
      only: propsToReload,
      onSuccess: () => {
        draft.discard()
        onPublished?.()
      },
      onError: () => draft.release(),
      onHttpException: handleFailure,
      onNetworkError: handleFailure,
    })
  }

  const error = problem ?? Object.values(form.errors)[0] ?? null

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
            disabled={form.processing}
          >
            {submitButtonLabel(target, form.processing)}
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
              onChange={(event) => form.setData('title', event.target.value)}
            />
          </div>
          <div>
            <label htmlFor="composer-category" className={styles.label}>
              Category
            </label>
            <CategorySelect
              categories={target.categories}
              value={categoryId}
              onChange={(id) => form.setData('category_id', id)}
            />
          </div>
          <div>
            <label htmlFor="composer-tags" className={styles.label}>
              Tags
            </label>
            <TagInput
              value={tags}
              suggestions={target.tagSuggestions}
              onChange={(names) => form.setData('tag_names', names)}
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
            onChange={(value) => form.setData('content_markdown', value)}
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

function submissionFor(target: ComposerTarget, data: ComposerData) {
  const { content_markdown } = data
  switch (target.kind) {
    case 'new-thread':
      return {
        method: 'post',
        url: threadsPath(),
        data: { ...data, title: (data.title ?? '').trim() },
      } as const
    case 'reply':
      return {
        method: 'post',
        url: threadPostsPath(target.thread),
        data: {
          content_markdown,
          reply_to_post_id: target.replyTo?.id ?? null,
        },
      } as const
    case 'edit':
      return {
        method: 'patch',
        url: postPath(target.post),
        data: { content_markdown },
      } as const
  }
}

// A reply or an edit comes back to its thread. If that is the page already on
// screen, only the posts need to be sent again.
function usePropsToReload(target: ComposerTarget): string[] {
  const page = usePage<Partial<ThreadsShowProps> & Record<string, unknown>>()
  if (
    target.kind === 'new-thread' ||
    page.component !== 'Forum/Threads/Show' ||
    page.props.thread?.id !== target.thread.id
  ) {
    return []
  }
  return ['thread', 'posts', 'viewer_state', 'post_number']
}
