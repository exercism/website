import React from 'react'
import type { ForumTrack } from '@/components/forum/types'

interface TrackSelectProps {
  id: string
  tracks: ForumTrack[]
  value: string | null
  onChange: (trackSlug: string | null) => void
  noTrackLabel?: string
  ariaLabel?: string
  disabled?: boolean
  // Shown for a track that isn't in the list, such as one that is no
  // longer active.
  currentTitle?: string
}

// The track a thread is about. It is optional, and a thread about no track is
// General.
export function TrackSelect({
  id,
  tracks,
  value,
  onChange,
  noTrackLabel = 'General (no track)',
  ariaLabel,
  disabled,
  currentTitle,
}: TrackSelectProps) {
  const listed = tracks.some((track) => track.slug === value)
  return (
    <div className="c-select">
      <select
        id={id}
        aria-label={ariaLabel}
        disabled={disabled}
        value={value ?? ''}
        onChange={(event) => onChange(event.target.value || null)}
      >
        <option value="">{noTrackLabel}</option>
        {value && !listed && (
          <option value={value}>{currentTitle ?? value}</option>
        )}
        {tracks.map((track) => (
          <option key={track.slug} value={track.slug}>
            {track.title}
          </option>
        ))}
      </select>
    </div>
  )
}
