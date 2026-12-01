import React from 'react'
import { useHighlighting } from '@/hooks/use-syntax-highlighting'
import styles from './MarkdownContent.module.css'

// The server renders the HTML from the post's markdown. The browser colours
// its code blocks.
export function MarkdownContent({ html }: { html: string }) {
  const ref = useHighlighting<HTMLDivElement>(html)

  return (
    <div
      ref={ref}
      className={`c-textual-content --base ${styles.content}`}
      dangerouslySetInnerHTML={{ __html: html }}
    />
  )
}
