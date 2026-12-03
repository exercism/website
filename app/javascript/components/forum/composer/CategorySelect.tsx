import React from 'react'
import type { ForumCategory } from '@/components/forum/types'
import fields from '../common/Fields.module.css'

interface CategorySelectProps {
  categories: ForumCategory[]
  value: number | null
  onChange: (categoryId: number | null) => void
}

// Subcategories are listed in a group under their parent.
export function CategorySelect({
  categories,
  value,
  onChange,
}: CategorySelectProps) {
  return (
    <div className={fields.select}>
      <div className="c-select">
        <select
          id="composer-category"
          value={value ?? ''}
          onChange={(event) =>
            onChange(event.target.value ? Number(event.target.value) : null)
          }
          required
        >
          <option value="">Choose a category</option>
          {categories.map((category) => (
            <optgroup key={category.id} label={category.name}>
              <option value={category.id}>{category.name}</option>
              {(category.subcategories ?? []).map((child) => (
                <option key={child.id} value={child.id}>
                  {child.name}
                </option>
              ))}
            </optgroup>
          ))}
        </select>
      </div>
    </div>
  )
}
