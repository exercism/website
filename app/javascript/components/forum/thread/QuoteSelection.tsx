import React, { useEffect, useState } from 'react'
import type { ForumThreadRef } from '@/components/forum/types'
import { useViewer } from '@/hooks/forum/use-viewer'
import { buildQuote } from '@/utils/forum/markdown-editing'
import { replyPath } from '@/utils/forum/urls'
import { openReplyDock } from '@/hooks/forum/use-reply-dock'
import { QuoteIcon } from '../icons'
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
 * When the reader selects text inside one post, a "Quote" button appears above
 * it. Pressing it adds exactly the selected text, as a quote, to the docked
 * reply composer, opening it if it is closed.
 */
export function QuoteSelection({ thread }: { thread: ForumThreadRef }) {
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
    if (!viewer?.is_onboarded) {
      window.location.assign(replyPath(thread, replyTo?.number))
      return
    }
    openReplyDock(
      {
        thread: { id: thread.id, slug: thread.slug, title: thread.title },
        replyTo,
      },
      {
        markdown: buildQuote(selection.text, selection.handle),
        handle: selection.handle,
      }
    )
    window.getSelection()?.removeAllRanges()
  }

  return (
    <button
      type="button"
      className={styles.button}
      style={{ top: selection.top, left: selection.left }}
      // Keep the selection alive: a mousedown on a button would otherwise clear it.
      onMouseDown={(event) => event.preventDefault()}
      onClick={handleQuote}
    >
      <QuoteIcon className={styles.icon} />
      Quote
    </button>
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
  const range = selection.getRangeAt(0)
  const startPost = closestPost(range.startContainer)
  const endPost = closestPost(range.endContainer)
  if (!startPost || startPost !== endPost) {
    return null
  }
  const rect = range.getBoundingClientRect()
  return {
    text,
    handle: startPost.dataset.postHandle ?? '',
    postId: Number(startPost.dataset.postId),
    postNumber: Number(startPost.dataset.postNumber),
    top: rect.top + window.scrollY - 40,
    left: rect.left + window.scrollX + rect.width / 2,
  }
}

function closestPost(node: Node): HTMLElement | null {
  const element = node instanceof HTMLElement ? node : node.parentElement
  return (
    element
      ?.closest<HTMLElement>('[data-post-number] .c-textual-content')
      ?.closest('[data-post-number]') ?? null
  )
}
