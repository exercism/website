import React from 'react'
import { Link } from '@inertiajs/react'
import { tagPath } from '@/utils/forum/urls'
import styles from './TagPill.module.css'

export function TagPill({ tag }: { tag: string }) {
  return (
    <Link href={tagPath(tag)} className={styles.tag}>
      {tag}
    </Link>
  )
}
