import React from 'react'
import type { ForumTrack } from '@/components/forum/types'
import styles from './TrackLabel.module.css'

// The track a thread is about, or General when it is about none.
export function TrackLabel({ track }: { track: ForumTrack | null }) {
  return <span className={styles.label}>{track ? track.title : 'General'}</span>
}
