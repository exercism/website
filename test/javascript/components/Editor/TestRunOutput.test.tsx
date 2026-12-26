import React from 'react'
import { screen, render } from '@testing-library/react'
import '@testing-library/jest-dom/extend-expect'
import { TestRunOutput } from '../../../../app/javascript/components/editor/testComponents/TestRunOutput'
import {
  TestRun,
  TestRunStatus,
  TestStatus,
} from '../../../../app/javascript/components/editor/types'

test('shows test run output for a test runner without results per test', async () => {
  const testRun: TestRun = {
    uuid: null,
    highlightjsLanguage: 'javascript',
    tasks: [],
    links: { self: '' },
    submissionUuid: '123',
    status: TestRunStatus.FAIL,
    tests: [],
    features: [],
    message: 'Unable to run tests',
    messageHtml: 'Unable to run tests',
    output: '',
    outputHtml: '',
  }

  render(<TestRunOutput testRun={testRun} />)

  expect(screen.getByText('Unable to run tests')).toBeInTheDocument()
})

test('shows tests for a test runner with results per test', async () => {
  const testRun: TestRun = {
    uuid: null,
    highlightjsLanguage: 'javascript',
    tasks: [],
    links: { self: '' },
    submissionUuid: '123',
    status: TestRunStatus.FAIL,
    message: '',
    tests: [
      {
        name: 'equal to 1',
        status: TestStatus.FAIL,
        testCode: '212',
        message: 'Failed test',
        messageHtml: 'Failed test',
        output: '',
        outputHtml: '',
      },
    ],
    features: ['results_per_test'],
    output: '',
    messageHtml: '',
    outputHtml: 'Unable to run tests',
  }

  render(<TestRunOutput testRun={testRun} />)

  expect(screen.getByText('equal to 1')).toBeInTheDocument()
})
