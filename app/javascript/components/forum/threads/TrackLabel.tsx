import React from 'react'
import type { ForumTrack } from '@/components/forum/types'
import styles from './TrackLabel.module.css'

// The track a thread is about. A thread about no track shows nothing, because
// most threads are about none and the label would only repeat "General".
export function TrackLabel({ track }: { track: ForumTrack | null }) {
  if (!track) return null
  return <span className={styles.label}>{track.title}</span>
}
