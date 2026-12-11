import React, { useEffect, useRef, useState } from 'react'
import { previewMarkdown } from '@/utils/forum/api'
import { reportError } from '@/utils/forum/report-error'
import { useAppTranslation } from '@/i18n/useAppTranslation'
import { MarkdownContent } from '../post/MarkdownContent'
import styles from './MarkdownPreview.module.css'

// Each render is a request, so the preview waits for a pause in typing.
const DELAY_MS = 500

/**
 * The composer's preview, rendered by the server (`Markdown::ParseForForum`)
 * so that it matches the published post exactly, with @mentions linked. The
 * New conversation form passes its own `renderMarkdown`, which uses the
 * messages' rules (`Markdown::ParseForConversations`). The last render stays on
 * screen until the next one arrives.
 */
export function MarkdownPreview({
  markdown,
  renderMarkdown = previewMarkdown,
}: {
  markdown: string
  renderMarkdown?: (markdown: string) => Promise<string>
}): JSX.Element {
  const { t } = useAppTranslation(
    'components/forum/composer/MarkdownPreview.tsx'
  )
  const [html, setHtml] = useState('')
  // A failed request (a 429, for example) leaves the last render, and the
  // next edit tries again.
  const [failed, setFailed] = useState(false)

  // Responses can arrive out of order. Numbering the requests lets a slow,
  // older response be dropped once a newer one has been shown.
  const lastRequest = useRef(0)
  const lastShown = useRef(0)
  // A draft opened in the composer is rendered at once, with no pause.
  const isFirstRender = useRef(true)

  // Drops any response that arrives after the composer closes.
  const mounted = useRef(false)
  useEffect(() => {
    mounted.current = true
    return () => {
      mounted.current = false
    }
  }, [])

  useEffect(() => {
    const delay = isFirstRender.current ? 0 : DELAY_MS
    isFirstRender.current = false

    if (markdown.trim() === '') {
      lastShown.current = ++lastRequest.current
      setHtml('')
      setFailed(false)
      return
    }

    const timer = setTimeout(() => {
      const id = ++lastRequest.current
      renderMarkdown(markdown)
        .then((rendered) => {
          if (!mounted.current || id <= lastShown.current) return
          lastShown.current = id
          setHtml(rendered)
          setFailed(false)
        })
        .catch((error: unknown) => {
          reportError(error)
          if (mounted.current && id > lastShown.current) setFailed(true)
        })
    }, delay)
    return () => clearTimeout(timer)
  }, [markdown, renderMarkdown])

  return (
    <div className={styles.preview}>
      {html !== '' ? (
        <MarkdownContent html={html} />
      ) : failed ? (
        <p className={styles.unavailable}>{t('unavailable')}</p>
      ) : (
        <p className={styles.placeholder}>{t('placeholder')}</p>
      )}
    </div>
  )
}
