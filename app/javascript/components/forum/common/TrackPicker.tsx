import React, { useMemo } from 'react'
import { TrackSelect, TrackLogo } from '@/components/common/TrackSelect'
import type { ForumTrackOption } from '@/components/forum/types'
import fields from './Fields.module.css'

// An entry in the dropdown. "all" shows the all-tracks icon, "track" shows the
// track's icon, and "plain" (General, or a track that is no longer offered)
// has no icon.
interface Choice {
  kind: 'all' | 'track' | 'plain'
  // The track's slug, or the value the entry stands for ("general" or null).
  slug: string | null
  title: string
  iconUrl: string
}

interface TrackPickerProps {
  tracks: ForumTrackOption[]
  value: string | null
  onChange: (slug: string | null) => void
  // Offers an "Any track" entry. Its value is null.
  anyLabel?: string
  // Offers an entry for a thread about no track. Its value is null, so it can't
  // be used with anyLabel.
  generalLabel?: string
  ariaLabel: string
  disabled?: boolean
  // Shown for a track that isn't in the list, such as one that is no longer
  // active.
  currentTitle?: string
  size?: 'single' | 'multi'
}

// Threads about no track. The filters don't offer it, but a URL or a typed search
// can ask for it, and the dropdown then shows it.
const GENERAL = 'general'

// The website's track dropdown, for the forum's pickers and filters.
export function TrackPicker({
  tracks,
  value,
  onChange,
  anyLabel,
  generalLabel,
  ariaLabel,
  disabled,
  currentTitle,
  size = 'single',
}: TrackPickerProps) {
  const choices = useMemo(() => {
    const list: Choice[] = []
    if (anyLabel) {
      list.push({ kind: 'all', slug: null, title: anyLabel, iconUrl: '' })
    }
    if (generalLabel) {
      list.push({
        kind: 'plain',
        slug: null,
        title: generalLabel,
        iconUrl: '',
      })
    }
    if (value && !tracks.some((t) => t.slug === value)) {
      list.push({
        kind: 'plain',
        slug: value,
        title: value === GENERAL ? 'General (no track)' : currentTitle ?? value,
        iconUrl: '',
      })
    }
    tracks.forEach((t) =>
      list.push({
        kind: 'track',
        slug: t.slug,
        title: t.title,
        iconUrl: t.iconUrl,
      })
    )
    return list
  }, [tracks, anyLabel, generalLabel, value, currentTitle])

  const selected = choices.find((c) => c.slug === value) ?? choices[0]

  return (
    <div role="group" aria-label={ariaLabel} className={fields.picker}>
      <TrackSelect<Choice>
        tracks={choices}
        value={selected}
        setValue={(choice) => onChange(choice.slug)}
        size={size}
        disabled={disabled}
        SelectedComponent={SelectedChoice}
        OptionComponent={OptionChoice}
      />
    </div>
  )
}

function Logo({ choice }: { choice: Choice }) {
  if (choice.kind === 'plain') return null
  return <TrackLogo track={choice} />
}

function SelectedChoice({ option }: { option: Choice }) {
  return (
    <>
      <Logo choice={option} />
      <div className="track-title">{option.title}</div>
    </>
  )
}

function OptionChoice({ option }: { option: Choice }) {
  return (
    <>
      <Logo choice={option} />
      <div className="title">{option.title}</div>
    </>
  )
}
