import React, { useEffect } from 'react'
import { useHighlighting } from '@/hooks/use-syntax-highlighting'
import { localizeTimes } from '@/utils/forum/local-time'
import styles from './MarkdownContent.module.css'

// The server renders the HTML from the post's markdown. The browser colours
// its code blocks, and shows its dates and times in the reader's time zone.
// The server can't know that time zone, so it renders the UTC text, and the
// rewrite happens in an effect, after hydration.
export function MarkdownContent({ html }: { html: string }) {
  const ref = useHighlighting<HTMLDivElement>(html)

  useEffect(() => {
    if (ref.current) {
      localizeTimes(ref.current)
    }
  }, [ref, html])

  return (
    <div
      ref={ref}
      className={`c-textual-content --base ${styles.content}`}
      dangerouslySetInnerHTML={{ __html: html }}
    />
  )
}
