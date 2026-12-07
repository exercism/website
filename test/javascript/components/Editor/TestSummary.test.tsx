import React from 'react'
import { render, fireEvent, screen } from '@testing-library/react'
import '@testing-library/jest-dom/extend-expect'
import { TestSummary } from '../../../../app/javascript/components/editor/testComponents/TestSummary'
import { TestStatus } from '../../../../app/javascript/components/editor/types'

test('shows test details', async () => {
  const test = {
    name: 'first test',
    status: TestStatus.PASS,
    testCode: 'assert(false, Year.isLeap())',
    output: 'debug',
    outputHtml: 'debug',
    message: 'message',
    messageHtml: 'message',
    index: 2,
  }

  render(<TestSummary test={test} defaultOpen={false} language="javascript" />)
  fireEvent.click(screen.getByText('first test'))

  expect(screen.getByText('Test 2')).toBeVisible()
  expect(screen.getByText('debug')).toBeVisible()
  expect(screen.getByText('message')).toBeVisible()
})

test('hides output', async () => {
  const test = {
    name: 'first test',
    status: TestStatus.PASS,
    testCode: '',
    message: '',
    messageHtml: '',
    output: '',
    outputHtml: '',
  }

  render(<TestSummary test={test} defaultOpen={false} language="javascript" />)
  fireEvent.click(screen.getByText('first test'))

  expect(screen.queryByText('Your Output')).not.toBeInTheDocument()
})

test('hides message', async () => {
  const test = {
    name: 'first test',
    status: TestStatus.PASS,
    testCode: '',
    output: '',
    outputHtml: '',
    message: '',
    messageHtml: '',
  }

  render(<TestSummary test={test} defaultOpen={false} language="javascript" />)
  fireEvent.click(screen.getByText('first test'))

  expect(screen.queryByText('Test Error')).not.toBeInTheDocument()
})

test('shows Test Error header for message when tests errored', async () => {
  const test = {
    name: 'first test',
    status: TestStatus.ERROR,
    testCode: '',
    output: '',
    outputHtml: '',
    message: 'Unable to run code',
    messageHtml: 'Unable to run code',
  }

  render(<TestSummary test={test} defaultOpen={false} language="javascript" />)
  fireEvent.click(screen.getByText('first test'))

  expect(screen.getByText('Test Error')).toBeInTheDocument()
})

test('shows Test Failure header for message when tests failed', async () => {
  const test = {
    name: 'first test',
    status: TestStatus.FAIL,
    testCode: '',
    output: '',
    outputHtml: '',
    message: 'expected 2',
    messageHtml: 'expected 2',
  }

  render(<TestSummary test={test} defaultOpen={false} language="javascript" />)
  fireEvent.click(screen.getByText('first test'))

  expect(screen.getByText('Test Failure')).toBeInTheDocument()
})

test('shows message without a header when tests passed', async () => {
  const test = {
    name: 'first test',
    status: TestStatus.PASS,
    testCode: '',
    output: '',
    outputHtml: '',
    message: 'all good',
    messageHtml: 'all good',
  }

  render(<TestSummary test={test} defaultOpen={false} language="javascript" />)
  fireEvent.click(screen.getByText('first test'))

  expect(screen.getByText('all good')).toBeInTheDocument()
  expect(screen.queryByRole('heading', { level: 3 })).not.toBeInTheDocument()
})
