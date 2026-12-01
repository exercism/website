jest.mock(
  '../../../../../app/javascript/components/editor/FileEditorCodeMirror'
)

import React from 'react'
import { waitFor, screen, act } from '@testing-library/react'
import { render } from '../../../test-utils'
import '@testing-library/jest-dom/extend-expect'
import Editor from '../../../../../app/javascript/components/Editor'
import { buildEditor } from './buildEditor'
import userEvent from '@testing-library/user-event'
import { EDITOR_SETTINGS_STORAGE_KEY } from '../../../../../app/javascript/components/editor/useDefaultSettings'

beforeEach(() => {
  localStorage.clear()
})

test('change theme', async () => {
  render(<Editor {...buildEditor()} />)

  userEvent.click(screen.getByAltText('Settings'))
  userEvent.click(screen.getByLabelText('Dark'))

  await waitFor(() => {
    expect(screen.queryByText('Theme: material-ocean')).toBeInTheDocument()
  })
})

test('change keybindings', async () => {
  render(<Editor {...buildEditor()} />)

  userEvent.click(screen.getByAltText('Settings'))
  userEvent.click(await screen.findByLabelText('Vim'))
  act(() => userEvent.click(document.body))

  await waitFor(() => {
    expect(screen.getByText('Keybindings: vim')).toBeInTheDocument()
  })
})

test('shows the keybindings option without a feature flag', async () => {
  render(
    <Editor {...buildEditor({ overrides: { features: { theme: false } } })} />
  )

  userEvent.click(screen.getByAltText('Settings'))

  expect(await screen.findByLabelText('Vim')).toBeInTheDocument()
  expect(screen.getByLabelText('Emacs')).toBeInTheDocument()
})

test('remembers the chosen keybindings', async () => {
  const { unmount } = render(<Editor {...buildEditor()} />)

  userEvent.click(screen.getByAltText('Settings'))
  userEvent.click(await screen.findByLabelText('Vim'))
  act(() => userEvent.click(document.body))

  await waitFor(() => {
    expect(screen.getByText('Keybindings: vim')).toBeInTheDocument()
  })

  unmount()
  render(<Editor {...buildEditor()} />)

  expect(screen.getByText('Keybindings: vim')).toBeInTheDocument()
})

test('change wrapping', async () => {
  render(<Editor {...buildEditor()} />)

  userEvent.click(screen.getByAltText('Settings'))
  userEvent.click(screen.getAllByLabelText('Off')[0])

  await waitFor(() => {
    expect(screen.queryByText('Wrap: off')).toBeInTheDocument()
  })
})

test('change "Tab mode"', async () => {
  render(<Editor {...buildEditor()} />)

  userEvent.click(screen.getByAltText('Settings'))
  userEvent.click(screen.getAllByLabelText('Editor')[0])

  await waitFor(() => {
    expect(screen.queryByText('Tab behavior: captured')).toBeInTheDocument()
  })
})

test('remembers the chosen settings after a reload', async () => {
  const { unmount } = render(<Editor {...buildEditor()} />)

  userEvent.click(screen.getByAltText('Settings'))
  userEvent.click(screen.getAllByLabelText('Off')[0])
  userEvent.click(screen.getByLabelText('Accessibility'))

  await waitFor(() => {
    expect(screen.queryByText('Tab behavior: default')).toBeInTheDocument()
  })

  unmount()
  render(<Editor {...buildEditor()} />)

  expect(screen.getByText('Wrap: off')).toBeInTheDocument()
  expect(screen.getByText('Tab behavior: default')).toBeInTheDocument()
  expect(
    JSON.parse(localStorage.getItem(EDITOR_SETTINGS_STORAGE_KEY) as string)
  ).toEqual({ wrap: 'off', tabBehavior: 'default', keybindings: 'default' })
})

test('falls back to the defaults when the saved settings are corrupt', () => {
  localStorage.setItem(EDITOR_SETTINGS_STORAGE_KEY, '{not json')

  render(<Editor {...buildEditor()} />)

  expect(screen.getByText('Wrap: on')).toBeInTheDocument()
  expect(screen.getByText('Tab behavior: captured')).toBeInTheDocument()
})
