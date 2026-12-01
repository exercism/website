// Deps
import React from 'react'

// Test deps
import { render, screen } from '@testing-library/react'
import '@testing-library/jest-dom/extend-expect'

// Component
import { SubmissionsSummaryTable } from '../../../../app/javascript/components/maintaining/SubmissionsSummaryTable'

test('renders component', () => {
  const { container } = render(
    <SubmissionsSummaryTable
      submissions={[
        {
          uuid: 1,
          testsStatus: 'passed',
          representationStatus: 'queued',
          analysisStatus: 'approved',
        },
      ]}
    />
  )

  expect(screen.getByText('passed')).toBeInTheDocument()
  expect(screen.getByText('queued')).toBeInTheDocument()
  expect(screen.getByText('approved')).toBeInTheDocument()
})
