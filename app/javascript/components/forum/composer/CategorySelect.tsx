import React from 'react'
import type { ForumCategory } from '@/components/forum/types'
import { ForumSelect, categoryChoices } from '../common/ForumSelect'

interface CategorySelectProps {
  categories: ForumCategory[]
  value: number | null
  onChange: (categoryId: number | null) => void
  ariaLabel?: string
}

// Each area is listed under its category.
export function CategorySelect({
  categories,
  value,
  onChange,
  ariaLabel = 'Category',
}: CategorySelectProps) {
  return (
    <ForumSelect<number | null>
      ariaLabel={ariaLabel}
      choices={[
        { value: null, label: 'Choose a category' },
        ...categoryChoices(categories, (category) => category.id),
      ]}
      value={value}
      onChange={onChange}
    />
  )
}
