import React, { useEffect, useRef, useState } from 'react'
import { usePage } from '@inertiajs/react'
import type { SearchIndexProps } from '@/components/forum/types'
import { useViewer } from '@/hooks/forum/use-viewer'
import { fetchSearchProps } from '@/utils/forum/search-props'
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
  const choices = useFilterChoices(usePage().version, value)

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

// The categories to choose from, which a thread page doesn't have. If they
// can't load, the browser goes to the search page, with the search so far. The
// track picker loads the tracks itself.
function useFilterChoices(version: string | null, q: string): Choices | null {
  const [choices, setChoices] = useState<Choices | null>(null)
  const latestQ = useRef(q)
  latestQ.current = q

  useEffect(() => {
    let live = true
    fetchSearchProps(searchPath(), ['categories'], version)
      .then((props) => live && setChoices(props))
      .catch(
        () =>
          live &&
          window.location.assign(
            `${searchPath({ q: latestQ.current.trim() })}#filters`
          )
      )
    return () => {
      live = false
    }
  }, [version])

  return choices
}
