import React, { useEffect, useRef, useState, type CSSProperties } from 'react'
import { FloatingOverlay } from '@floating-ui/react'
import { router } from '@inertiajs/react'
import type { ThreadsShowProps } from '@/components/forum/types'
import {
  clampDockHeight,
  loadDockHeight,
  saveDockHeight,
} from '@/utils/forum/dock-height'
import {
  confirmLosingEdit,
  useReplyDock,
  type ReplyDockTarget,
} from '@/hooks/forum/use-reply-dock'
import { useFitToVisualViewport } from '@/hooks/use-fit-to-visual-viewport'
import { useMediaQuery } from '@/hooks/use-media-query'
import { useDragResize } from '@/hooks/forum/use-drag-resize'
import { requestEditorFocus } from '@/utils/forum/editor-focus'
import { useAppTranslation } from '@/i18n/useAppTranslation'
import { LoadingSpinner } from '../common/LoadingSpinner'
import { PostDialog } from '../common/PostDialog'
import { ChevronDownIcon, TrashLinesIcon } from '../icons'
import deleteStyles from '../post/DeletePostModal.module.css'
import { Composer } from './Composer'
import { headingFor, type ComposerTarget } from './composer-target'
import styles from './ReplyDock.module.css'

const KEYBOARD_STEP = 40

/**
 * The composer for replies and edits, docked to the bottom of the screen so
 * the reader can keep scrolling the thread while writing. The forum layout
 * renders it, so it stays open across forum pages. Dragging the top edge
 * resizes it. On phones it takes the whole screen, and can be minimised to a bar
 * so the reader can see the thread. A spacer the same height as
 * the dock sits at the end of the page, so the last post can scroll above it.
 */
export function ReplyDock() {
  const { t } = useAppTranslation('components/forum/composer/ReplyDock.tsx')
  const target = useReplyDock((state) => state.target)
  const draft = useReplyDock((state) => state.draft)
  const quote = useReplyDock((state) => state.quote)
  const close = useReplyDock((state) => state.close)
  const hasUnsavedEdit = useReplyDock((state) => state.hasUnsavedEdit)
  const pendingDiscard = useReplyDock((state) => state.pendingDiscard)
  const isMinimised = useReplyDock((state) => state.isMinimised)
  const dockRef = useRef<HTMLElement>(null)
  const [height, setHeight] = useState<number | null>(null)
  useThreadsComingBack()

  useEffect(() => {
    if (target && height === null) {
      setHeight(loadDockHeight(window.innerHeight))
    }
  }, [target, height])

  // A window that gets shorter would leave the dock taller than the screen.
  useEffect(() => {
    const fit = () =>
      setHeight((current) =>
        current === null ? null : clampDockHeight(current, window.innerHeight)
      )
    window.addEventListener('resize', fit)
    return () => window.removeEventListener('resize', fit)
  }, [])

  // An edit has no draft, so the browser asks before the page closes. The dock
  // stays open on the forum's other pages.
  useEffect(() => {
    if (!hasUnsavedEdit) {
      return
    }
    const ask = (event: BeforeUnloadEvent) => event.preventDefault()
    window.addEventListener('beforeunload', ask)
    return () => window.removeEventListener('beforeunload', ask)
  }, [hasUnsavedEdit])

  useEffect(() => {
    if (!isMinimised) {
      requestEditorFocus(dockRef.current)
    }
  }, [isMinimised])

  const isPhone = useMediaQuery('(max-width: 640px)')
  const isFullScreen =
    isPhone && target !== null && height !== null && !isMinimised
  useFitToVisualViewport(dockRef, isFullScreen)

  const drag = useDragResize({
    size: height ?? 0,
    resize: (next) => {
      const clamped = clampDockHeight(next, window.innerHeight)
      setHeight(clamped)
      return clamped
    },
    save: saveDockHeight,
    sizeAt: (event) => window.innerHeight - event.clientY,
    keyStep: (key) =>
      key === 'ArrowUp'
        ? KEYBOARD_STEP
        : key === 'ArrowDown'
        ? -KEYBOARD_STEP
        : 0,
  })

  if (!target || height === null) {
    return null
  }

  const heightStyle = { '--dock-height': `${height}px` } as CSSProperties

  return (
    <>
      <div className={styles.spacer} style={heightStyle} aria-hidden="true" />
      {isFullScreen && (
        <FloatingOverlay lockScroll className={styles.backdrop} />
      )}
      <section
        ref={dockRef}
        className={`${styles.dock} ${isMinimised ? styles.minimised : ''}`}
        style={heightStyle}
        data-reply-dock
        aria-label={target.edit ? t('editLabel') : t('replyLabel')}
      >
        <div
          className={styles.handle}
          role="separator"
          aria-orientation="horizontal"
          aria-label={t('resize')}
          aria-valuenow={Math.round(height)}
          tabIndex={0}
          {...drag}
        >
          <span className={styles.grip} />
        </div>
        {isMinimised && (
          <button
            type="button"
            className={styles.bar}
            aria-expanded={false}
            autoFocus
            onClick={() => useReplyDock.setState({ isMinimised: false })}
          >
            <span className={styles.barTitle}>
              {headingFor(composerTarget(target))}
            </span>
            <span className={`btn-default btn-xs ${styles.maximise}`}>
              <ChevronDownIcon />
              {t('maximise')}
            </span>
          </button>
        )}
        <div className={styles.body}>
          {draft === undefined ? (
            <LoadingSpinner label={t('loadingDraft')} />
          ) : (
            <Composer
              key={target.edit ? `edit-${target.edit.id}` : target.thread.id}
              target={composerTarget(target)}
              draft={draft}
              quote={quote}
              variant="docked"
              onClose={() => confirmLosingEdit(close)}
              onUnsavedEdit={(hasUnsavedEdit) =>
                useReplyDock.setState({ hasUnsavedEdit })
              }
              onPublished={close}
              onMinimise={() => useReplyDock.setState({ isMinimised: true })}
            />
          )}
        </div>
      </section>
      <PostDialog
        open={pendingDiscard !== null}
        icon={<TrashLinesIcon />}
        tone="red"
        eyebrow={
          target?.edit
            ? t('discardEdit.eyebrow', { number: target.edit.number })
            : undefined
        }
        title={t('discardEdit.title')}
        description={t('discardEdit.description')}
        onClose={() => useReplyDock.setState({ pendingDiscard: null })}
        button={
          <button
            type="button"
            className={`btn-s ${deleteStyles.delete}`}
            onClick={() => {
              const discard = pendingDiscard
              useReplyDock.setState({
                pendingDiscard: null,
                hasUnsavedEdit: false,
              })
              discard?.()
            }}
          >
            {t('discardEdit.button')}
          </button>
        }
      />
    </>
  )
}

function composerTarget({
  thread,
  replyTo,
  edit,
}: ReplyDockTarget): ComposerTarget {
  return edit
    ? {
        kind: 'edit',
        thread,
        post: { id: edit.id, number: edit.number },
        initialMarkdown: edit.initialMarkdown,
      }
    : { kind: 'reply', thread, replyTo }
}

// A thread that was hidden or moved can come back. Once the server has sent its
// page again, it takes replies again. Back only restores the page from history,
// which says nothing about the thread, and it doesn't count as a success.
function useThreadsComingBack() {
  useEffect(
    () =>
      router.on('success', ({ detail: { page } }) => {
        const { thread } = page.props as unknown as Partial<ThreadsShowProps>
        const { goneThreadId } = useReplyDock.getState()
        if (thread && thread.id === goneThreadId) {
          useReplyDock.setState({ goneThreadId: null })
        }
      }),
    []
  )
}
