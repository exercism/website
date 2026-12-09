import React, { type ReactNode } from 'react'
import { GraphicalIcon } from '@/components/common/GraphicalIcon'
import type { ForumTrack } from '@/components/forum/types'
import { useForumTracks } from '@/hooks/forum/use-forum-tracks'
import { useAppTranslation } from '@/i18n/useAppTranslation'
import styles from './ForumTracks.module.css'

/**
 * Loads the tracks for whatever it wraps, usually a TrackPicker, and hands
 * them to its children. The pages don't send the tracks, so the request starts
 * as soon as this is on the screen, and every picker on the page shares it.
 *
 * Until the list arrives, the children get null and a small spinner sits where
 * the dropdown's arrow is, so the picker can already show the chosen track.
 */
export function ForumTracks({
  children,
}: {
  children: (tracks: ForumTrack[] | null) => ReactNode
}) {
  const { t } = useAppTranslation('components/forum/common/ForumTracks.tsx')
  const tracks = useForumTracks()
  const isLoading = tracks === null

  return (
    <div
      className={`${styles.tracks} ${isLoading ? styles.loading : ''}`}
      aria-busy={isLoading}
    >
      {children(tracks)}
      {isLoading && (
        <span
          className={styles.spinner}
          role="status"
          aria-label={t('loading')}
        >
          <GraphicalIcon icon="spinner" className="animate-spin-slow" />
        </span>
      )}
    </div>
  )
}
