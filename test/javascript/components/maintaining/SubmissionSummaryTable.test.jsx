// Deps
import React from 'react'

// Test deps
import { act, render, screen } from '@testing-library/react'
import '@testing-library/jest-dom/extend-expect'

// Component
import { SubmissionsSummaryTable } from '../../../../app/javascript/components/maintaining/SubmissionsSummaryTable'
import consumer from '../../../../app/javascript/utils/action-cable-consumer'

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

test('keeps one subscription while submissions arrive', () => {
  const create = jest
    .spyOn(consumer.subscriptions, 'create')
    .mockReturnValue({ unsubscribe: jest.fn() })
  render(<SubmissionsSummaryTable submissions={[]} />)
  const { received } = create.mock.calls[0][1]

  act(() => received({ submission: { uuid: 1, testsStatus: 'queued' } }))
  act(() => received({ submission: { uuid: 2, testsStatus: 'failed' } }))
  act(() => received({ submission: { uuid: 1, testsStatus: 'passed' } }))

  expect(screen.getByText('passed')).toBeInTheDocument()
  expect(screen.getByText('failed')).toBeInTheDocument()
  expect(screen.queryByText('queued')).not.toBeInTheDocument()
  expect(create).toHaveBeenCalledTimes(1)
})
