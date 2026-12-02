import React from 'react'
import { render, screen } from '@testing-library/react'
import '@testing-library/jest-dom/extend-expect'
import { CategorySummary } from '../../../../app/javascript/components/profile/contributions-summary/CategorySummary'
import type { ContributionCategory } from '../../../../app/javascript/components/types'

test('prints "No rep" when rep is 0', async () => {
  const category: ContributionCategory = {
    id: 'building',
    metricCount: 0,
    reputation: 0,
  }

  render(<CategorySummary category={category} />)

  expect(screen.getByText('No rep')).toBeInTheDocument()
})
