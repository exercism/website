import React from 'react'
import type { ForumCategory } from '@/components/forum/types'
import { useAppTranslation } from '@/i18n/useAppTranslation'
import { ForumSelect, categoryChoices } from '../common/ForumSelect'

interface CategorySelectProps {
  categories: ForumCategory[]
  value: string | null
  onChange: (categoryId: string | null) => void
}

// Each area is listed under its category.
export function CategorySelect({
  categories,
  value,
  onChange,
}: CategorySelectProps) {
  const { t } = useAppTranslation(
    'components/forum/composer/CategorySelect.tsx'
  )
  return (
    <ForumSelect<string | null>
      ariaLabel={t('category')}
      choices={[
        { value: null, label: t('chooseCategory') },
        ...categoryChoices(categories, (category) => category.id),
      ]}
      value={value}
      onChange={onChange}
    />
  )
}
