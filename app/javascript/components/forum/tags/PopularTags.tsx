import React from 'react'
import type { ForumTag } from '@/components/forum/types'
import { TagPill } from './TagPill'
import styles from './PopularTags.module.css'

export function PopularTags({ tags }: { tags: ForumTag[] }) {
  if (tags.length === 0) {
    return null
  }
  return (
    <section className={styles.box} aria-labelledby="popular-tags-heading">
      <h2 id="popular-tags-heading" className={styles.heading}>
        Popular tags
      </h2>
      <div className={styles.tags}>
        {tags.map((tag) => (
          <TagPill key={tag.name} tag={tag.name} />
        ))}
      </div>
    </section>
  )
}
