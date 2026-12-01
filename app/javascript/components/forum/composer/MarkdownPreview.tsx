import React, { useEffect, useState } from 'react'
import { previewMarkdown } from '@/utils/forum/api'
import { reportError } from '@/utils/forum/report-error'
import { MarkdownContent } from '../post/MarkdownContent'
import styles from './MarkdownPreview.module.css'

// Each preview is a request, so it waits for a real pause in typing.
const PREVIEW_DELAY_MS = 1200

// Renders the markdown on the server, so the preview matches
// the published post exactly (spoilers and code blocks included).
export function MarkdownPreview({ markdown }: { markdown: string }) {
  const [html, setHtml] = useState('')
  const [isUpdating, setIsUpdating] = useState(false)
  // A failed request (a 429, for example) keeps the last good preview, and the
  // next edit tries again.
  const [hasFailed, setHasFailed] = useState(false)

  useEffect(() => {
    if (markdown.trim() === '') {
      setHtml('')
      setHasFailed(false)
      return
    }
    let cancelled = false
    setIsUpdating(true)
    const timer = setTimeout(() => {
      previewMarkdown(markdown)
        .then((result) => {
          if (!cancelled) {
            setHtml(result)
            setHasFailed(false)
          }
        })
        .catch((error: unknown) => {
          reportError(error)
          if (!cancelled) {
            setHasFailed(true)
          }
        })
        .finally(() => {
          if (!cancelled) {
            setIsUpdating(false)
          }
        })
    }, PREVIEW_DELAY_MS)
    return () => {
      cancelled = true
      clearTimeout(timer)
    }
  }, [markdown])

  return (
    <div className={styles.preview} aria-live="polite" aria-busy={isUpdating}>
      {hasFailed && <p className={styles.unavailable}>Preview unavailable</p>}
      {html !== '' ? (
        <MarkdownContent html={html} />
      ) : (
        !hasFailed && (
          <p className={styles.placeholder}>
            Your post will appear here as you write it.
          </p>
        )
      )}
    </div>
  )
}
