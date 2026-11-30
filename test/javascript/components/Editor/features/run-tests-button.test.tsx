jest.mock(
  '../../../../../app/javascript/components/editor/FileEditorCodeMirror'
)

import React from 'react'
import { screen } from '@testing-library/react'
import userEvent from '@testing-library/user-event'
import { render } from '../../../test-utils'
import '@testing-library/jest-dom/extend-expect'
import Editor from '../../../../../app/javascript/components/Editor'
import { buildEditor } from './buildEditor'

test('run tests is enabled if initial submission is null', async () => {
  render(<Editor {...buildEditor()} />)

  expect(screen.getByRole('button', { name: 'Run Tests' })).not.toBeDisabled()

  localStorage.clear()
})

test('run tests button announces its keyboard shortcut', async () => {
  render(<Editor {...buildEditor()} />)

  // jsdom isn't an Apple platform, so the shortcut uses Ctrl.
  expect(screen.getByRole('button', { name: 'Run Tests' })).toHaveAttribute(
    'aria-keyshortcuts',
    'Control+Enter'
  )

  localStorage.clear()
})

test('run tests button and results prompt show the shortcut keys', async () => {
  const { container } = render(<Editor {...buildEditor()} />)

  // jsdom isn't an Apple platform, so the keys show Ctrl.
  const buttonKeys = container.querySelector('.run-tests-btn .kb-shortcut')
  expect(buttonKeys).toHaveTextContent('Ctrl')
  expect(buttonKeys).toHaveAttribute('aria-hidden', 'true')

  userEvent.click(await screen.findByRole('tab', { name: 'Results' }))
  await screen.findByRole('tabpanel', { name: 'Results' })

  const promptKeys = container.querySelector('.run-tests-prompt .--kb')
  expect(promptKeys).toHaveTextContent('Ctrl')
  expect(promptKeys).toHaveAttribute('aria-hidden', 'true')

  // Hidden keys don't change the buttons' accessible names.
  expect(screen.getByRole('button', { name: 'Run tests' })).toBeInTheDocument()
  expect(screen.getByRole('button', { name: 'Run Tests' })).toBeInTheDocument()

  localStorage.clear()
})
