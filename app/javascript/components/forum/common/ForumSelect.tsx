import React from 'react'
import { SingleSelect } from '@/components/common/SingleSelect'
import type { ForumCategory } from '@/components/forum/types'
import { CategoryIcon } from '../categories/CategoryIcon'
import {
  categoryToneClass,
  toneClass,
  type CategoryKind,
} from '../categories/category-tone'
import fields from './Fields.module.css'

export interface SelectChoice<V> {
  value: V
  label: string
  // An area under its category, indented in the list.
  nested?: boolean
  // What the closed dropdown says, if it isn't the label.
  selectedLabel?: string
  // A smaller line above the closed dropdown's label, such as an area's
  // category, so neither is cut short.
  selectedContext?: string
  // Sets the colour of a category's square. Other choices have no square.
  toneClass?: string
  // A category's icon on a tile in its colour, as on its card, in place of
  // the square. "all" is All threads.
  kind?: CategoryKind | 'all'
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
        // On a phone, a list left open would hang over the page as it
        // scrolls, so scrolling closes it.
        closeOnScroll
        SelectedComponent={Selected}
        OptionComponent={Option}
      />
    </div>
  )
}

function Selected<V>({ option }: { option: SelectChoice<V> }) {
  return (
    <>
      {option.kind ? (
        <IconTile kind={option.kind} />
      ) : (
        option.toneClass && (
          <span className={`${fields.square} ${option.toneClass}`} />
        )
      )}
      <div className="track-title">
        {option.selectedContext && (
          <span className={fields.context}>{option.selectedContext}</span>
        )}
        {option.selectedLabel ?? option.label}
      </div>
    </>
  )
}

function Option<V>({ option }: { option: SelectChoice<V> }) {
  if (option.kind && !option.nested) {
    return (
      <div className={`title ${fields.withIcon}`}>
        <IconTile kind={option.kind} />
        {option.label}
      </div>
    )
  }

  return (
    <div
      className={`title ${option.nested ? fields.nested : ''} ${
        option.nested && option.kind ? fields.underIcon : ''
      } ${option.toneClass && !option.nested ? fields.category : ''}`}
    >
      {/* A category's square, or an area's under a category's icon. */}
      {option.toneClass && (!option.nested || option.kind) && (
        <span className={`${fields.square} ${option.toneClass}`} />
      )}
      {option.label}
    </div>
  )
}

// A category's icon on a small tile in its colour.
function IconTile({ kind }: { kind: CategoryKind | 'all' }) {
  return (
    <span
      className={`${fields.iconTile} ${toneClass(kind)}`}
      aria-hidden="true"
    >
      <CategoryIcon kind={kind} />
    </span>
  )
}

// The categories as choices, each with its colour, and its areas under it.
export function categoryChoices<V>(
  categories: ForumCategory[],
  valueOf: (category: ForumCategory) => V
): SelectChoice<V>[] {
  return categories.flatMap((category) => [
    {
      value: valueOf(category),
      label: category.name,
      toneClass: categoryToneClass(category),
    },
    ...(category.subcategories ?? []).map((area) => ({
      value: valueOf(area),
      label: area.name,
      nested: true,
      selectedLabel: `${category.name} › ${area.name}`,
      toneClass: categoryToneClass(category),
    })),
  ])
}
