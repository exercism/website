// i18n-key-prefix: tagsFilter
// i18n-namespace: components/student/tracks-list
import React, { useState, useEffect, useRef, useCallback } from 'react'
import { createPortal } from 'react-dom'
import { TagOptionList } from './TagOptionList'
import { GraphicalIcon } from '../../common/GraphicalIcon'
import { TagOption } from '../TracksList'
import { useAppTranslation } from '@/i18n/useAppTranslation'

export const TagsFilter = ({
  options,
  setTags,
  value,
  numTracks,
  stateContainer,
}: {
  options: readonly TagOption[]
  setTags: (tags: string[]) => void
  value: string[]
  numTracks: number
  // Where "Showing all N tracks" goes: above the list, out of the search bar.
  stateContainer: HTMLElement | null
}): JSX.Element => {
  const { t } = useAppTranslation('components/student/tracks-list')
  const [expanded, setExpanded] = useState(false)
  const [selectedTags, setSelectedTags] = useState<string[]>(value)
  const [hasExpandedEver, markAsExpanded] = useState(false)

  const dialogRef = useRef<HTMLDivElement>(null)
  const filterButtonRef = useRef<HTMLButtonElement>(null)

  useEffect(() => {
    if (expanded) {
      if (!dialogRef.current) {
        return
      }

      dialogRef.current.focus()
      markAsExpanded(true)
    } else if (hasExpandedEver) {
      if (!filterButtonRef.current) {
        return
      }

      filterButtonRef.current.focus()
    }
  }, [expanded, hasExpandedEver])

  useEffect(() => {
    if (!expanded) {
      return
    }

    const handleEscape = (e: KeyboardEvent) => {
      if (e.key !== 'Escape') {
        return
      }

      e.stopPropagation()
      setExpanded(false)
    }

    document.addEventListener('keyup', handleEscape)
    return () => {
      document.removeEventListener('keyup', handleEscape)
    }
  }, [expanded])

  useEffect(() => {
    setSelectedTags(value)
  }, [value])

  const handleReset = useCallback(
    (e) => {
      e.preventDefault()

      setSelectedTags([])
      setTags([])
      setExpanded(false)
    },
    [setTags]
  )

  return (
    <>
      <button
        ref={filterButtonRef}
        onClick={() => setExpanded(!expanded)}
        className="--filter-btn"
        aria-haspopup="true"
        aria-expanded={expanded}
      >
        <span className="hidden sm:block sm:me-12">
          {t('tagsFilter.filterBy')}
        </span>
        <GraphicalIcon icon="chevron-down" />
      </button>
      <div
        ref={dialogRef}
        tabIndex={-1}
        role="dialog"
        aria-label={t('tagsFilter.filterTracksLabel')}
        className="--tag-option-list"
        {...(expanded ? {} : { hidden: true })}
      >
        <TagOptionList
          selectedTags={selectedTags}
          options={options}
          setSelectedTags={setSelectedTags}
          onSubmit={() => {
            setTags(selectedTags)
            setExpanded(false)
          }}
          onClose={() => setExpanded(false)}
        />
      </div>
      {stateContainer
        ? createPortal(
            <div className="--state">
              <p>{t('tagsFilter.showingAll', { count: numTracks })}</p>
              {value !== undefined && value.length > 0 ? (
                <button onClick={handleReset} className="--reset-btn">
                  <GraphicalIcon icon="reset" />
                  {t('tagsFilter.resetFilters')}
                </button>
              ) : null}
            </div>,
            stateContainer
          )
        : null}
    </>
  )
}
