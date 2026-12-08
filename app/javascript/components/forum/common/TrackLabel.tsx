import React from 'react'
import { missingTrackIconErrorHandler } from '@/components/common/imageErrorHandler'
import type { ForumTrack } from '@/components/forum/types'
import { placeholderIconUrl } from '@/utils/forum/placeholders'
import styles from './TrackLabel.module.css'

// The track a thread is about, with its icon. A thread about no track shows nothing, because
// most threads are about none and the label would only repeat "General".
export function TrackLabel({ track }: { track: ForumTrack | null }) {
  if (!track) return null
  return (
    <span className={styles.label}>
      <img
        src={placeholderIconUrl('tracks', track.slug)}
        alt=""
        className={styles.icon}
        onError={missingTrackIconErrorHandler}
      />
      {track.title}
    </span>
  )
}
