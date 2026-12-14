import React, { useEffect, useMemo } from 'react'
import { TrackSelect, TrackLogo } from '@/components/common/TrackSelect'
import type { ForumTrack } from '@/components/forum/types'
import { useAppTranslation } from '@/i18n/useAppTranslation'
import fields from './Fields.module.css'

// An entry in the dropdown. "all" (Any track) shows the generic track icon,
// "none" (No track) an empty hexagon, "track" the track's icon, and "plain" (a
// track that is no longer offered) no icon.
interface Choice {
  kind: 'all' | 'none' | 'track' | 'plain'
  // The track's slug, or the value the entry stands for ("general" or null).
  slug: string | null
  title: string
  iconUrl: string
}

interface TrackPickerProps {
  // Null while the tracks load (see ForumTracks).
  tracks: ForumTrack[] | null
  value: string | null
  onChange: (slug: string | null) => void
  // Offers an "Any track" entry. Its value is null.
  anyLabel?: string
  // Offers an entry for a thread about no track. Its value is null, so it can't
  // be used with anyLabel.
  generalLabel?: string
  ariaLabel: string
  disabled?: boolean
  // The chosen track, as the page has it. It shows while the tracks load, and
  // for a track that isn't in the list, such as one that is no longer active.
  current?: ForumTrack | null
  // Clears a track that the loaded list doesn't have, such as one from a link.
  // If the list can't be loaded, it is empty, and the track stays.
  dropUnlisted?: boolean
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
  current,
  dropUnlisted,
}: TrackPickerProps) {
  const { t } = useAppTranslation('components/forum/common/TrackPicker.tsx')
  const isListed = tracks?.some((t) => t.slug === value) ?? false
  const isDropped =
    dropUnlisted && value !== null && !isListed && (tracks?.length ?? 0) > 0
  useEffect(() => {
    if (isDropped) {
      onChange(null)
    }
    // onChange is a new function on every render.
    // eslint-disable-next-line react-hooks/exhaustive-deps
  }, [isDropped])

  const choices = useMemo(() => {
    const list: Choice[] = []
    if (anyLabel) {
      list.push({ kind: 'all', slug: null, title: anyLabel, iconUrl: '' })
    }
    if (generalLabel) {
      list.push({
        kind: 'none',
        slug: null,
        title: generalLabel,
        iconUrl: '',
      })
    }
    if (value && !isListed) {
      list.push(unlistedChoice(value, current, t('noTrack')))
    }
    tracks?.forEach((t) =>
      list.push({
        kind: 'track',
        slug: t.slug,
        title: t.title,
        iconUrl: t.iconUrl,
      })
    )
    return list
  }, [tracks, anyLabel, generalLabel, value, isListed, current, t])

  const selected = choices.find((c) => c.slug === value) ?? choices[0]

  return (
    <div role="group" aria-label={ariaLabel} className={fields.picker}>
      <TrackSelect<Choice>
        tracks={choices}
        value={selected}
        setValue={(choice) => onChange(choice.slug)}
        disabled={disabled}
        filter={{
          label: t('filterTracks'),
          noMatchesLabel: (
            <span className={fields.noMatches}>
              <EmptyHexagon />
              {t('noMatches')}
            </span>
          ),
          // "Any track" would otherwise match "rac", for Racket.
          textOf: (choice) => (choice.slug ? choice.title : ''),
        }}
        SelectedComponent={SelectedChoice}
        OptionComponent={OptionChoice}
      />
    </div>
  )
}

// The chosen track when it isn't in the list. The page's copy of the track
// gives its title and icon, and otherwise the dropdown shows the slug.
function unlistedChoice(
  value: string,
  current: ForumTrack | null | undefined,
  noTrackLabel: string
): Choice {
  if (value === GENERAL) {
    return { kind: 'none', slug: value, title: noTrackLabel, iconUrl: '' }
  }
  if (current?.slug === value) {
    return { kind: 'track', ...current }
  }
  return { kind: 'plain', slug: value, title: value, iconUrl: '' }
}

function Logo({ choice }: { choice: Choice }) {
  if (choice.kind === 'plain') return null
  if (choice.kind === 'none') return <EmptyHexagon />
  return <TrackLogo track={choice} />
}

// The outline of a track icon with nothing in it, in light grey, for No track
// and for the message when the filter matches no tracks.
// It has the generic icon's class, so it is the same size.
function EmptyHexagon() {
  return (
    <svg
      className={`c-icon all ${fields.emptyHexagon}`}
      viewBox="0 0 42 42"
      fill="none"
      aria-hidden
    >
      <path
        d="M19.25 1.01c1.08-.62 2.42-.62 3.5 0l14.69 8.48a3.5 3.5 0 0 1 1.75 3.03v16.96a3.5 3.5 0 0 1-1.75 3.03L22.75 40.99c-1.08.62-2.42.62-3.5 0L4.56 32.51a3.5 3.5 0 0 1-1.75-3.03V12.52a3.5 3.5 0 0 1 1.75-3.03L19.25 1.01Z"
        stroke="currentColor"
        strokeWidth="1.5"
      />
    </svg>
  )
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
