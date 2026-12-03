import React from 'react'
import { SingleSelect } from '@/components/common/SingleSelect'
import type { ForumCategory } from '@/components/forum/types'
import fields from './Fields.module.css'

export interface SelectChoice<V> {
  value: V
  label: string
  // An area under its category, indented in the list.
  nested?: boolean
}

interface ForumSelectProps<V> {
  choices: SelectChoice<V>[]
  value: V
  onChange: (value: V) => void
  // The dropdown's accessible name, usually the label shown above it.
  ariaLabel: string
  disabled?: boolean
}

/**
 * The forum's dropdown for a plain list of choices, such as a category or an
 * exercise. It is the website's dropdown, the same one the track picker uses,
 * so every field in the forum opens the same styled list.
 */
export function ForumSelect<V>({
  choices,
  value,
  onChange,
  ariaLabel,
  disabled,
}: ForumSelectProps<V>) {
  const selected = choices.find((c) => c.value === value) ?? choices[0]

  return (
    <div role="group" aria-label={ariaLabel} className={fields.picker}>
      <SingleSelect<SelectChoice<V>>
        options={choices}
        value={selected}
        setValue={(choice) => onChange(choice.value)}
        disabled={disabled}
        SelectedComponent={Selected}
        OptionComponent={Option}
      />
    </div>
  )
}

function Selected<V>({ option }: { option: SelectChoice<V> }) {
  return <div className="track-title">{option.label}</div>
}

function Option<V>({ option }: { option: SelectChoice<V> }) {
  return (
    <div className={`title ${option.nested ? fields.nested : ''}`}>
      {option.label}
    </div>
  )
}

// The categories as choices, each area under its category.
export function categoryChoices<V>(
  categories: ForumCategory[],
  valueOf: (category: ForumCategory) => V
): SelectChoice<V>[] {
  return categories.flatMap((category) => [
    { value: valueOf(category), label: category.name },
    ...(category.subcategories ?? []).map((area) => ({
      value: valueOf(area),
      label: area.name,
      nested: true,
    })),
  ])
}
