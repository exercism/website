jest.mock(
  '../../../../../app/javascript/components/editor/FileEditorCodeMirror'
)

import React, { act } from 'react'
import { waitFor, screen, fireEvent } from '@testing-library/react'
import userEvent from '@testing-library/user-event'
import '@testing-library/jest-dom/extend-expect'
import { rest } from 'msw'
import { setupServer } from 'msw/node'
import Editor from '../../../../../app/javascript/components/Editor'
import { render } from '../../../test-utils'
import { buildEditor } from './buildEditor'

let submissionRequests: string[] = []

const server = setupServer(
  rest.post('https://exercism.test/submissions', (req, res, ctx) => {
    submissionRequests.push(JSON.stringify(req.body))

    return res(
      ctx.json({
        submission: {
          uuid: '123',
          tests_status: 'queued',
          links: {
            cancel: 'https://exercism.test/cancel',
            testRun: 'https://exercism.test/test_run',
          },
        },
      })
    )
  }),
  rest.get('https://exercism.test/test_run', (req, res, ctx) => {
    return res(
      ctx.json({
        test_run: {
          submission_uuid: '123',
          status: 'queued',
          message: '',
          tests: [],
          links: {
            self: 'https://exercism.test/test_run',
          },
        },
      })
    )
  })
)

beforeAll(() => {
  server.listen()
})
beforeEach(() => {
  submissionRequests = []
})
afterEach(() => {
  localStorage.clear()
  server.resetHandlers()
})
afterAll(() => {
  server.close()
})

const pressShortcut = async () => {
  await act(async () => {
    userEvent.click(screen.getByRole('button', { name: 'Press Mod-Enter' }))
  })
}

test('the shortcut runs the tests with the code just typed', async () => {
  // buildEditor only autosaves every 500s, so the files would be stale if
  // the shortcut didn't pick up the editor's contents itself.
  render(<Editor {...buildEditor()} />)

  fireEvent.change(screen.getByTestId('editor-value'), {
    target: { value: 'class Lasagna; end' },
  })
  await pressShortcut()

  expect(await screen.findByText('Running tests…')).toBeInTheDocument()
  await waitFor(() => expect(submissionRequests).toHaveLength(1))
  expect(submissionRequests[0]).toContain('class Lasagna; end')
})

test('the shortcut does nothing while tests are running', async () => {
  render(<Editor {...buildEditor()} />)

  await pressShortcut()
  expect(await screen.findByText('Running tests…')).toBeInTheDocument()
  expect(screen.getByRole('button', { name: 'Run Tests' })).toBeDisabled()

  await pressShortcut()
  await act(async () => {
    await new Promise((resolve) => setTimeout(resolve, 100))
  })

  expect(submissionRequests).toHaveLength(1)
})

test('the shortcut does nothing when the code has not changed', async () => {
  const props = buildEditor({
    overrides: {
      defaultSubmissions: [
        {
          uuid: '123',
          testRun: {
            status: 'fail',
            tests: [],
            links: {
              self: 'https://exercism.test/test_run',
            },
          },
          links: {
            cancel: 'https://exercism.test/cancel',
            testRun: 'https://exercism.test/test_run',
          },
        },
      ],
    },
  })
  render(<Editor {...props} />)

  expect(screen.getByRole('button', { name: 'Run Tests' })).toBeDisabled()

  await pressShortcut()
  await act(async () => {
    await new Promise((resolve) => setTimeout(resolve, 100))
  })

  expect(submissionRequests).toHaveLength(0)
})
