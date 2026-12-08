import React, { useEffect, useState } from 'react'
import { usePage } from '@inertiajs/react'
import type { SearchIndexProps } from '@/components/forum/types'
import { fetchSearchProps } from '@/hooks/forum/use-search-results'
import { useViewer } from '@/hooks/forum/use-viewer'
import { searchPath } from '@/utils/forum/urls'
import { LoadingSpinner } from '../common/LoadingSpinner'
import { AdvancedSearch } from './AdvancedSearch'

type Choices = Pick<SearchIndexProps, 'categories' | 'tracks'>

// The advanced search's fields on any forum page. They read and write the
// filters in the search's text.
export function FilterFields({
  value,
  onChange,
}: {
  value: string
  onChange: (value: string) => void
}) {
  const signedIn = useViewer() !== null
  const choices = useFilterChoices(usePage().version)

  return choices ? (
    <AdvancedSearch
      value={value}
      onChange={onChange}
      categories={choices.categories}
      tracks={choices.tracks}
      signedIn={signedIn}
    />
  ) : (
    <LoadingSpinner label="Loading the filters" />
  )
}

// The categories and tracks to choose from, which a thread page doesn't have. If
// they can't load, the browser goes to the search page.
function useFilterChoices(version: string | null): Choices | null {
  const [choices, setChoices] = useState<Choices | null>(null)

  useEffect(() => {
    let live = true
    fetchSearchProps(searchPath(), ['categories', 'tracks'], version)
      .then((props) => live && setChoices(props))
      .catch(() => live && window.location.assign(`${searchPath()}#filters`))
    return () => {
      live = false
    }
  }, [version])

  return choices
}
