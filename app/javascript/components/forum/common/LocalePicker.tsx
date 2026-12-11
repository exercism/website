import React from 'react'
import type { ForumLocale } from '@/components/forum/types'
import { ForumSelect } from './ForumSelect'

interface LocalePickerProps {
  locales: ForumLocale[]
  value: string | null
  onChange: (locale: string | null) => void
  // The entry for no language, such as "Any language" in a filter. Its value
  // is null.
  noneLabel: string
  ariaLabel: string
  disabled?: boolean
}

// The dropdown of the languages a Translation thread can be about.
export function LocalePicker({
  locales,
  value,
  onChange,
  noneLabel,
  ariaLabel,
  disabled,
}: LocalePickerProps) {
  return (
    <ForumSelect<string | null>
      ariaLabel={ariaLabel}
      disabled={disabled}
      choices={[
        { value: null, label: noneLabel },
        ...locales.map(({ code, name }) => ({ value: code, label: name })),
      ]}
      value={value}
      onChange={onChange}
    />
  )
}
