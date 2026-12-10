import React, { useEffect, useRef, useState } from 'react'
import { usePage } from '@inertiajs/react'
import type { SearchIndexProps } from '@/components/forum/types'
import { useViewer } from '@/hooks/forum/use-viewer'
import { OutdatedPageError, fetchSearchProps } from '@/utils/forum/search-props'
import { searchPath } from '@/utils/forum/urls'
import { useAppTranslation } from '@/i18n/useAppTranslation'
import { LoadingSpinner } from '../common/LoadingSpinner'
import { AdvancedSearch } from './AdvancedSearch'

type Choices = Pick<SearchIndexProps, 'categories'>

// The advanced search's fields on any forum page. They read and write the
// filters in the search's text.
export function FilterFields({
  value,
  onChange,
}: {
  value: string
  onChange: (value: string) => void
}) {
  const { t } = useAppTranslation('components/forum/search/FilterFields.tsx')
  const signedIn = useViewer() !== null
  const { choices, failed, retry } = useFilterChoices(usePage().version, value)

  if (failed) {
    return (
      <p role="alert">
        {t('failed')}{' '}
        <button type="button" onClick={retry}>
          {t('tryAgain')}
        </button>
      </p>
    )
  }

  return choices ? (
    <AdvancedSearch
      value={value}
      onChange={onChange}
      categories={choices.categories}
      signedIn={signedIn}
    />
  ) : (
    <LoadingSpinner label={t('loadingFilters')} />
  )
}

// The categories to choose from, which a thread page doesn't have. The track
// picker loads the tracks itself. If the page is older than the server, only a
// full page load can get them, so the browser goes to the search page with the
// search so far.
function useFilterChoices(version: string | null, q: string) {
  const [choices, setChoices] = useState<Choices | null>(null)
  const [failed, setFailed] = useState(false)
  const [attempt, setAttempt] = useState(0)
  const latestQ = useRef(q)
  latestQ.current = q

  useEffect(() => {
    let live = true
    fetchSearchProps(searchPath(), ['categories'], version)
      .then((props) => live && setChoices(props))
      .catch((error) => {
        if (!live) {
          return
        }
        if (error instanceof OutdatedPageError) {
          window.location.assign(
            `${searchPath({ q: latestQ.current.trim() })}#filters`
          )
          return
        }
        setFailed(true)
      })
    return () => {
      live = false
    }
  }, [version, attempt])

  return {
    choices,
    failed,
    retry: () => {
      setFailed(false)
      setAttempt((n) => n + 1)
    },
  }
}
