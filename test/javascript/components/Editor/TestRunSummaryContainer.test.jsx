import React from 'react'
import { screen } from '@testing-library/react'
import { render } from '../../test-utils'
import '@testing-library/jest-dom/extend-expect'
import { TestRunSummaryContainer } from '../../../../app/javascript/components/editor/testComponents/TestRunSummaryContainer'
import {
  TestRunStatus,
  TestStatus,
} from '../../../../app/javascript/components/editor/types'
import { TestRunChannel } from '../../../../app/javascript/channels/testRunChannel'

jest.mock('../../../../app/javascript/channels/testRunChannel')

beforeEach(() => {
  TestRunChannel.mockClear()
})

test('hides cancel button if test run has resolved', async () => {
  render(
    <TestRunSummaryContainer
      onUpdate={jest.fn()}
      testRun={{
        features: { tests: [], programs: [] },
        id: null,
        submissionUuid: '123',
        status: TestRunStatus.PASS,
        message: '',
        tests: [],
        links: {
          self: 'https://exercism.test/test_run',
        },
      }}
    />
  )

  expect(screen.queryByText('Cancel')).not.toBeInTheDocument()
})

test('show header when all tests pass', async () => {
  render(
    <TestRunSummaryContainer
      onUpdate={jest.fn()}
      testRun={{
        features: { tests: [], programs: [] },
        id: null,
        submissionUuid: '123',
        status: TestRunStatus.PASS,
        message: '',
        tests: [],
        links: {
          self: 'https://exercism.test/test_run',
        },
      }}
    />
  )

  expect(screen.getByText('All tests passed')).toBeInTheDocument()
})

test('show header when test run fails', async () => {
  render(
    <TestRunSummaryContainer
      onUpdate={jest.fn()}
      testRun={{
        features: { tests: [], programs: [] },
        id: null,
        submissionUuid: '123',
        status: TestRunStatus.FAIL,
        message: '',
        tests: [
          {
            name: 'test 1',
            status: TestStatus.FAIL,
          },
          {
            name: 'test 2',
            status: TestStatus.FAIL,
          },
        ],
        links: {
          self: 'https://exercism.test/test_run',
        },
      }}
    />
  )

  expect(screen.getByText('Tests failed')).toBeInTheDocument()
  expect(screen.queryByText('All tests passed')).not.toBeInTheDocument()
})

test('shows test failures', async () => {
  render(
    <TestRunSummaryContainer
      onUpdate={jest.fn()}
      testRun={{
        features: { tests: [], programs: [] },
        id: null,
        submissionUuid: '123',
        status: TestRunStatus.FAIL,
        messageHtml: 'Unable to run tests',
        tests: [],
        outputHtml: '',
        links: {
          self: 'https://exercism.test/test_run',
        },
      }}
    />
  )

  expect(screen.getByText('Unable to run tests')).toBeInTheDocument()
})

test('subscribes to the test run of a real submission', async () => {
  render(
    <TestRunSummaryContainer
      onUpdate={jest.fn()}
      timeout={60000}
      testRunner={{ averageTestDuration: 3 }}
      testRun={{
        features: { tests: [], programs: [] },
        id: null,
        submissionUuid: '123',
        status: TestRunStatus.QUEUED,
        tests: [],
        links: {
          self: 'https://exercism.test/test_run',
        },
      }}
    />
  )

  expect(TestRunChannel).toHaveBeenCalledTimes(1)
  expect(TestRunChannel.mock.calls[0][0].submissionUuid).toBe('123')
})

test('does not subscribe for the faux submission', async () => {
  render(
    <TestRunSummaryContainer
      onUpdate={jest.fn()}
      timeout={60000}
      testRunner={{ averageTestDuration: 3 }}
      testRun={{
        features: { tests: [], programs: [] },
        id: null,
        submissionUuid: 'faux-submission',
        status: TestRunStatus.QUEUED,
        tests: [],
        links: {
          self: '',
        },
      }}
    />
  )

  expect(TestRunChannel).not.toHaveBeenCalled()
})

const queuedTestRun = {
  id: null,
  submissionUuid: '123',
  status: TestRunStatus.QUEUED,
  tests: [],
  links: {
    self: 'https://exercism.test/test_run',
  },
}

const renderContainer = (testRun, onUpdate = jest.fn()) => {
  const element = (testRun) => (
    <TestRunSummaryContainer
      onUpdate={onUpdate}
      timeout={60000}
      testRunner={{ averageTestDuration: 3 }}
      testRun={testRun}
    />
  )
  const { rerender, unmount } = render(element(testRun))

  return {
    rerender: (testRun) => rerender(element(testRun)),
    unmount,
  }
}

test('keeps one subscription while a queued test run changes', async () => {
  const { rerender } = renderContainer(queuedTestRun)

  rerender({ ...queuedTestRun, message: 'Still running' })

  expect(TestRunChannel).toHaveBeenCalledTimes(1)
  expect(TestRunChannel.mock.instances[0].disconnect).not.toHaveBeenCalled()
})

test('unsubscribes once the test run has a result', async () => {
  const { rerender } = renderContainer(queuedTestRun)

  rerender({ ...queuedTestRun, status: TestRunStatus.PASS })

  expect(TestRunChannel).toHaveBeenCalledTimes(1)
  expect(TestRunChannel.mock.instances[0].disconnect).toHaveBeenCalledTimes(1)
})

test('unsubscribes when the summary is removed', async () => {
  const { unmount } = renderContainer(queuedTestRun)

  unmount()

  expect(TestRunChannel.mock.instances[0].disconnect).toHaveBeenCalledTimes(1)
})

test('does not subscribe to a test run that already has a result', async () => {
  renderContainer({ ...queuedTestRun, status: TestRunStatus.FAIL })

  expect(TestRunChannel).not.toHaveBeenCalled()
})

test('passes a received test run to onUpdate', async () => {
  const onUpdate = jest.fn()
  renderContainer(queuedTestRun, onUpdate)
  const received = { ...queuedTestRun, status: TestRunStatus.PASS }

  TestRunChannel.mock.calls[0][1](received)

  expect(onUpdate).toHaveBeenCalledWith(received)
})

test('ignores a test run received after unsubscribing', async () => {
  const onUpdate = jest.fn()
  const { rerender } = renderContainer(queuedTestRun, onUpdate)
  rerender({ ...queuedTestRun, status: TestRunStatus.CANCELLED })
  onUpdate.mockClear()

  TestRunChannel.mock.calls[0][1]({
    ...queuedTestRun,
    status: TestRunStatus.PASS,
  })

  expect(onUpdate).not.toHaveBeenCalled()
})
