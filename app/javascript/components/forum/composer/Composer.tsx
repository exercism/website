import React, { useEffect, useRef, useState, type FormEvent } from 'react'
import { Trans } from 'react-i18next'
import type { ForumDraft } from '@/components/forum/types'
import { useDraft } from '@/hooks/forum/use-draft'
import { useThreadPageUpdates } from '@/hooks/forum/thread-page-updates'
import { useReplyDock, type DockQuote } from '@/hooks/forum/use-reply-dock'
import { addQuote, swapReplyMention } from '@/utils/forum/markdown-editing'
import { useAppTranslation } from '@/i18n/useAppTranslation'
import {
  draftKeyFor,
  headingFor,
  initialData,
  publish,
  publishProblem,
  replyHandle,
  submitButtonLabel,
  validate,
  type ComposerData,
  type ComposerTarget,
  type Problem,
} from './composer-target'
import { DraftIndicator } from './DraftIndicator'
import { MarkdownEditor, type MarkdownEditorHandle } from './MarkdownEditor'
import { MarkdownPreview } from './MarkdownPreview'
import { NewThreadFields } from './NewThreadFields'
import styles from './Composer.module.css'

const MARKDOWN_GUIDE = '/docs/mentoring/markdown'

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
  const { t } = useAppTranslation('components/forum/composer/Composer.tsx')
  const [data, setData] = useState<ComposerData>(() =>
    initialData(target, savedDraft)
  )
  const [processing, setProcessing] = useState(false)
  const [problem, setProblem] = useState<Problem | null>(null)
  const draft = useDraft(draftKeyFor(target))
  const threadPage = useThreadPageUpdates()

  const content = data.contentMarkdown
  const change = (changes: Partial<ComposerData>) => {
    setData((current) => ({ ...current, ...changes }))
    // Changing the marked field clears the mark.
    setProblem((current) =>
      current?.field && current.field in changes ? null : current
    )
  }
  const setContent = (update: (current: string) => string) =>
    setData((current) => ({
      ...current,
      contentMarkdown: update(current.contentMarkdown),
    }))

  // Quotes arrive from the thread page's Quote button while the dock is open.
  // They go at the editor's cursor, or at the end if it is still loading.
  const editor = useRef<MarkdownEditorHandle>(null)
  const addedQuoteId = useRef<number | null>(null)
  useEffect(() => {
    if (!quote || addedQuoteId.current === quote.id) {
      return
    }
    addedQuoteId.current = quote.id
    if (editor.current) {
      editor.current.insertQuote(quote)
    } else {
      setContent(
        (current) => addQuote(current, quote.markdown, quote.handle).text
      )
    }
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

  // A deleted thread takes no replies (ThreadView).
  const goneThreadId = useReplyDock((state) => state.goneThreadId)
  const isThreadGone =
    target.kind !== 'new-thread' && target.thread.id === goneThreadId

  const handleSubmit = async (event?: FormEvent) => {
    event?.preventDefault()
    if (processing || isThreadGone) {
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
      setProblem(publishProblem(target, error))
      return
    }
    // The button stays disabled, so the post can't be sent twice while the
    // page that shows it loads.
    draft.discard()
    onPublished?.()
  }

  // The page has Cancel and the submit button in its header. The modal and
  // the dock have them at the bottom, the modal with the draft's status
  // beside them. Cancelling keeps the draft.
  const isDock = variant === 'docked'
  // The dock sits on the thread page, which has its own h1.
  const Heading = isDock ? 'h2' : 'h1'
  const submitButton = (
    <button
      type="submit"
      className={`btn-primary ${isDock ? 'btn-xs' : 'btn-s'}`}
      disabled={processing || isThreadGone}
    >
      {submitButtonLabel(target, processing)}
    </button>
  )

  return (
    <form
      className={`${styles.composer} ${styles[variant]}`}
      data-composer
      onSubmit={handleSubmit}
    >
      <header className={styles.header}>
        <div className={styles.heading}>
          <Heading className={styles.title}>{headingFor(target)}</Heading>
        </div>
        <div className={styles.headerActions}>
          {variant !== 'modal' && (
            <DraftIndicator
              status={draft.status}
              className={styles.headerDraft}
            />
          )}
          {variant === 'standalone' && (
            <>
              <button
                type="button"
                className="btn-default btn-s"
                onClick={onClose}
              >
                {t('cancel')}
              </button>
              {submitButton}
            </>
          )}
        </div>
      </header>

      {problem && (
        <p className={styles.error} role="alert">
          {problem.message}
        </p>
      )}

      {target.kind === 'new-thread' && (
        <NewThreadFields
          categories={target.categories}
          data={data}
          invalidField={problem?.field}
          onChange={change}
        />
      )}

      <div
        className={styles.editorArea}
        data-invalid={problem?.field === 'contentMarkdown' || undefined}
      >
        <MarkdownEditor
          handleRef={editor}
          value={content}
          // A new thread starts at its title.
          autoFocus={target.kind !== 'new-thread'}
          placeholder={t('placeholder')}
          onChange={(value) => change({ contentMarkdown: value })}
          onSubmit={() => handleSubmit()}
          preview={<MarkdownPreview markdown={content} />}
        />
      </div>
      {variant === 'docked' && (
        <footer className={styles.footer}>
          <p className={styles.hint}>
            <Trans
              i18nKey="markdownHint"
              ns="components/forum/composer/Composer.tsx"
              components={{
                guide: (
                  <a href={MARKDOWN_GUIDE} target="_blank" rel="noreferrer" />
                ),
              }}
            />
          </p>
          <button
            type="button"
            className="btn-default btn-xs"
            onClick={onClose}
          >
            {t('cancel')}
          </button>
          {submitButton}
        </footer>
      )}
      {variant === 'modal' && (
        <footer className={styles.footer}>
          <DraftIndicator status={draft.status} />
          <button type="button" className="btn-default btn-s" onClick={onClose}>
            {t('cancel')}
          </button>
          {submitButton}
        </footer>
      )}
    </form>
  )
}
