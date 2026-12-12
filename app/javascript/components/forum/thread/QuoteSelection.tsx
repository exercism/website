import React, { useEffect, useState } from 'react'
import toast from 'react-hot-toast'
import type { ForumThreadRef } from '@/components/forum/types'
import { useViewer } from '@/hooks/forum/use-viewer'
import { copyToClipboard } from '@/utils/copyToClipboard'
import { buildQuote } from '@/utils/forum/markdown-editing'
import { threadRef } from '@/utils/forum/replying'
import { replyPath, threadPath } from '@/utils/forum/urls'
import { openReplyDock } from '@/hooks/forum/use-reply-dock'
import { useAppTranslation } from '@/i18n/useAppTranslation'
import { CopyIcon, QuoteIcon, ShareIcon } from '../icons'
import styles from './QuoteSelection.module.css'

interface Selection {
  text: string
  handle: string
  postId: number
  postNumber: number
  top: number
  left: number
}

/**
 * When the reader selects text inside one post, a toolbar appears above
 * it. "Quote" adds exactly the selected text, as a quote, to the docked reply
 * composer, opening it if it is closed. "Copy Quote" copies that quote, and
 * "Share" copies a link to the post. Moderators can see a deleted post's text,
 * and authors and moderators can see a post that others don't see as normal
 * (see PostModerationNote), but nobody can reply to either, so they have no toolbar.
 * A viewer who can't reply to the thread, such as a student in a locked one,
 * has no Quote.
 */
export function QuoteSelection({
  thread,
  canReply,
}: {
  thread: ForumThreadRef
  canReply: boolean
}) {
  const { t } = useAppTranslation('components/forum/thread/QuoteSelection.tsx')
  const viewer = useViewer()
  const [selection, setSelection] = useState<Selection | null>(null)

  useEffect(() => {
    const update = () => setSelection(readSelection())
    document.addEventListener('selectionchange', update)
    return () => document.removeEventListener('selectionchange', update)
  }, [])

  if (!selection) {
    return null
  }

  const handleQuote = () => {
    const replyTo =
      selection.postNumber > 1
        ? {
            id: selection.postId,
            number: selection.postNumber,
            handle: selection.handle,
          }
        : undefined
    // The reply page sends a visitor who can't post yet to sign in or onboard.
    if (!viewer?.isOnboarded) {
      window.location.assign(replyPath(thread, replyTo?.number))
      return
    }
    openReplyDock(
      { thread: threadRef(thread), replyTo },
      {
        markdown: buildQuote(selection.text, selection.handle),
        handle: selection.handle,
      }
    )
    window.getSelection()?.removeAllRanges()
  }

  const copy = async (text: string, message: string) => {
    if (await copyToClipboard(text)) {
      toast.success(message)
    }
    window.getSelection()?.removeAllRanges()
  }

  return (
    <div
      role="toolbar"
      aria-label={t('selectedText')}
      className={styles.toolbar}
      style={{ top: selection.top, left: selection.left }}
      // Keep the selection alive: a mousedown on a button would otherwise clear it.
      onMouseDown={(event) => event.preventDefault()}
    >
      {canReply && (
        <button type="button" data-shortcut="quote" onClick={handleQuote}>
          <QuoteIcon className={styles.icon} />
          {t('quote')}
        </button>
      )}
      <button
        type="button"
        onClick={() =>
          copy(buildQuote(selection.text, selection.handle), t('quoteCopied'))
        }
      >
        <CopyIcon className={styles.icon} />
        {t('copyQuote')}
      </button>
      <button
        type="button"
        onClick={() =>
          copy(
            `${window.location.origin}${threadPath(
              thread,
              selection.postNumber
            )}`,
            t('linkCopied')
          )
        }
      >
        <ShareIcon className={styles.icon} />
        {t('share')}
      </button>
    </div>
  )
}

function readSelection(): Selection | null {
  const selection = window.getSelection()
  if (!selection || selection.isCollapsed || selection.rangeCount === 0) {
    return null
  }
  const text = selection.toString()
  if (text.trim() === '') {
    return null
  }
  const range = withinContent(selection.getRangeAt(0))
  if (!range) {
    return null
  }
  const post = postContent(range.startContainer)?.closest<HTMLElement>(
    '[data-post-number]'
  )
  if (!post || post.dataset.postModerated) {
    return null
  }
  const rect = range.getBoundingClientRect()
  return {
    text,
    handle: post.dataset.postHandle ?? '',
    postId: Number(post.dataset.postId),
    postNumber: Number(post.dataset.postNumber),
    top: rect.top + window.scrollY - 54,
    left: rect.left + window.scrollX + rect.width / 2,
  }
}

/**
 * Returns the range trimmed to one post's text, or null if it takes in text
 * outside that post. A triple-click in Chrome or Safari selects a whole
 * paragraph by ending the range at the start of the next block. For the last
 * paragraph of a post, that block is outside the post's text, such as the
 * post's footer or the next post, but the range takes in none of its text.
 */
function withinContent(range: Range): Range | null {
  const content =
    postContent(range.startContainer) ?? postContent(range.endContainer)
  if (!content) {
    return null
  }
  const startsInside = content.contains(range.startContainer)
  const endsInside = content.contains(range.endContainer)
  if (startsInside && endsInside) {
    return range
  }

  const before = document.createRange()
  const after = document.createRange()
  if (!startsInside) {
    before.setStart(range.startContainer, range.startOffset)
    before.setEnd(content, 0)
  }
  if (!endsInside) {
    after.setStart(content, content.childNodes.length)
    after.setEnd(range.endContainer, range.endOffset)
  }
  if (before.toString().trim() !== '' || after.toString().trim() !== '') {
    return null
  }

  const trimmed = range.cloneRange()
  if (!startsInside) {
    trimmed.setStart(content, 0)
  }
  if (!endsInside) {
    trimmed.setEnd(content, content.childNodes.length)
  }
  return trimmed
}

function postContent(node: Node): HTMLElement | null {
  const element = node instanceof HTMLElement ? node : node.parentElement
  return (
    element?.closest<HTMLElement>('[data-post-number] .c-textual-content') ??
    null
  )
}
