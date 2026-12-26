import React from 'react'
import { screen, render } from '@testing-library/react'
import '@testing-library/jest-dom/extend-expect'
import { TestRunSummaryByStatusHeaderMessage } from '../../../../app/javascript/components/editor/testComponents/TestRunSummaryByStatusHeaderMessage'

test('returns message for a test runner without results per test', async () => {
  render(
    <TestRunSummaryByStatusHeaderMessage
      resultsPerTest={false}
      numFailedTests={2}
    />
  )

  expect(screen.getByText('Tests failed')).toBeInTheDocument()
})

test('returns message for a test runner with results per test', async () => {
  render(
    <TestRunSummaryByStatusHeaderMessage resultsPerTest numFailedTests={2} />
  )

  expect(screen.getByText('2 test failures')).toBeInTheDocument()
})
