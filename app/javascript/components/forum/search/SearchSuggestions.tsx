import React from 'react'
import type { Suggestion } from '@/hooks/forum/use-filter-suggestions'
import styles from './SearchSuggestions.module.css'

// The values offered under the search box for the filter being typed. Each
// option's id is the list's id and its index, for the box's
// aria-activedescendant.
export function SearchSuggestions({
  id,
  suggestions,
  active,
  onChoose,
}: {
  id: string
  suggestions: Suggestion[]
  active: number
  onChoose: (suggestion: Suggestion) => void
}) {
  return (
    <ul id={id} role="listbox" className={styles.dropdown}>
      {suggestions.map((suggestion, index) => (
        <li
          key={suggestion.insert}
          id={`${id}-${index}`}
          role="option"
          aria-selected={index === active}
          className={index === active ? styles.active : undefined}
          // Keeps the focus in the box.
          onMouseDown={(event) => event.preventDefault()}
          onClick={() => onChoose(suggestion)}
        >
          {suggestion.label}
        </li>
      ))}
    </ul>
  )
}
