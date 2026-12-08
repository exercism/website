import React, { useEffect, useMemo, useState } from 'react'
import { previewMarkdown } from '@/utils/forum/api'
import { reportError } from '@/utils/forum/report-error'
import { MarkdownContent } from '../post/MarkdownContent'
import styles from './MarkdownPreview.module.css'

// The server's render waits for a pause in typing, as each one is a request.
const SERVER_DELAY_MS = 1000

type Renderer = (markdown: string) => string

let rendererModule: Promise<{ renderPreview: Renderer }> | null = null

// The browser's renderer (marked) is its own chunk, loaded with the editor.
export function loadPreviewRenderer(): Promise<{ renderPreview: Renderer }> {
  rendererModule ??= import('@/utils/forum/render-preview').catch(
    (error: unknown) => {
      rendererModule = null
      throw error
    }
  )
  return rendererModule
}

/**
 * The composer's preview. The browser renders it on every keystroke, so it
 * keeps up with typing. Once the author pauses, the server's render replaces
 * it, so what they see matches the published post exactly: @mentions linked,
 * footnotes, and other sites' images as links.
 */
export function MarkdownPreview({
  markdown,
  bare = false,
}: {
  markdown: string // Without its own box, inside the editor's.
  bare?: boolean
}) {
  const [render, setRender] = useState<Renderer | null>(null)
  const [server, setServer] = useState<{ markdown: string; html: string }>()
  // A failed request (a 429, for example) leaves the browser's render, and
  // the next edit tries again.
  const [serverFailed, setServerFailed] = useState(false)

  useEffect(() => {
    let live = true
    loadPreviewRenderer()
      .then(({ renderPreview }) => live && setRender(() => renderPreview))
      .catch(reportError)
    return () => {
      live = false
    }
  }, [])

  useEffect(() => {
    if (markdown.trim() === '') {
      setServer(undefined)
      setServerFailed(false)
      return
    }
    let cancelled = false
    const timer = setTimeout(() => {
      previewMarkdown(markdown)
        .then((html) => {
          if (!cancelled) {
            setServer({ markdown, html })
            setServerFailed(false)
          }
        })
        .catch((error: unknown) => {
          reportError(error)
          if (!cancelled) {
            setServerFailed(true)
          }
        })
    }, SERVER_DELAY_MS)
    return () => {
      cancelled = true
      clearTimeout(timer)
    }
  }, [markdown])

  const browserHtml = useMemo(
    () => (render ? render(markdown) : ''),
    [render, markdown]
  )

  // The server's render while it is current, the browser's as the author
  // types, and the last server render if the browser's can't load.
  const html =
    markdown.trim() === ''
      ? ''
      : server?.markdown === markdown
      ? server.html
      : browserHtml || server?.html || ''

  return (
    <div
      className={`${styles.preview} ${bare ? styles.bare : ''}`}
      aria-live="polite"
    >
      {html !== '' ? (
        <MarkdownContent html={html} />
      ) : serverFailed && !render ? (
        <p className={styles.unavailable}>Preview unavailable</p>
      ) : (
        <p className={styles.placeholder}>
          Your post will appear here as you write it.
        </p>
      )}
    </div>
  )
}
