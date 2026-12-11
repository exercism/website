import React from 'react'
import styles from './ThreadTitle.module.css'

/**
 * A thread's title, from its titleHtml: the title as written, escaped by the
 * server, with its emoji and :lang-<track>: shortcodes turned into emoji and
 * track icons (Markdown::ParseForumTitle).
 */
export function ThreadTitle({
  html,
  className,
}: {
  html: string
  className?: string
}) {
  return (
    <span
      className={`${styles.title} ${className ?? ''}`}
      dangerouslySetInnerHTML={{ __html: html }}
    />
  )
}
