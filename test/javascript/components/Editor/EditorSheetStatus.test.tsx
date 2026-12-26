import React from 'react'
import { screen, render, fireEvent } from '@testing-library/react'
import '@testing-library/jest-dom/extend-expect'
import { EditorSheetStatus } from '../../../../app/javascript/components/editor/EditorSheetStatus'
import { EditorStatus } from '../../../../app/javascript/components/editor/useEditorStatus'
import {
  TestRunStatus,
  TestStatus,
  type TestRun,
} from '../../../../app/javascript/components/editor/types'

const testRun = (status: TestRunStatus, failing = 0, total = 0): TestRun =>
  ({
    status,
    features: { tests: ['results_per_test', 'task_ids'], programs: [] },
    tests: Array.from({ length: total }, (_, i) => ({
      name: `test ${i}`,
      status: i < failing ? TestStatus.FAIL : TestStatus.PASS,
    })),
  } as unknown as TestRun)

const renderStatus = (
  props: Partial<React.ComponentProps<typeof EditorSheetStatus>> = {}
) =>
  render(
    <EditorSheetStatus
      status={EditorStatus.INITIALIZED}
      isProcessing={false}
      haveFilesChanged={true}
      onClick={() => null}
      {...props}
    />
  )

test('before the first run', () => {
  renderStatus()

  expect(screen.getByText('Tests not run yet')).toBeInTheDocument()
})

test('while the tests run', () => {
  renderStatus({ isProcessing: true })

  expect(screen.getByText('Running tests…')).toBeInTheDocument()
})

test('counts the failing tests', () => {
  renderStatus({ testRun: testRun(TestRunStatus.FAIL, 3, 9) })

  expect(screen.getByText('3 of 9 tests failing')).toBeInTheDocument()
  expect(screen.getByText('Tap to see why')).toBeInTheDocument()
})

test('says the solution is ready once every test passes on the current code', () => {
  renderStatus({
    testRun: testRun(TestRunStatus.PASS, 0, 9),
    haveFilesChanged: false,
  })

  expect(screen.getByText('All tests passed')).toBeInTheDocument()
  expect(screen.getByText('Ready to submit')).toBeInTheDocument()
})

test('says when passing tests no longer reflect the code', () => {
  renderStatus({ testRun: testRun(TestRunStatus.PASS, 0, 9) })

  expect(screen.getByText('Your code has changed')).toBeInTheDocument()
})

test('shows why a run could not start', () => {
  renderStatus({
    status: EditorStatus.CREATE_SUBMISSION_FAILED,
    error: 'Unable to submit file. Please try again.',
  })

  expect(screen.getByText('Something went wrong')).toBeInTheDocument()
  expect(
    screen.getByText('Unable to submit file. Please try again.')
  ).toBeInTheDocument()
})

test('tapping it asks for the details', () => {
  const onClick = jest.fn()
  renderStatus({ onClick })

  fireEvent.click(screen.getByRole('button', { name: /Tests not run yet/ }))

  expect(onClick).toHaveBeenCalled()
})
