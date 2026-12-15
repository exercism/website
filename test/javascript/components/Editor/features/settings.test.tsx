jest.mock(
  '../../../../../app/javascript/components/editor/FileEditorCodeMirror'
)

import React from 'react'
import { waitFor, screen, fireEvent } from '@testing-library/react'
import { render } from '../../../test-utils'
import '@testing-library/jest-dom/extend-expect'
import Editor from '../../../../../app/javascript/components/Editor'
import { buildEditor } from './buildEditor'
import userEvent from '@testing-library/user-event'
import { rest } from 'msw'
import { setupServer } from 'msw/node'
import { EDITOR_SETTINGS_STORAGE_KEY } from '../../../../../app/javascript/components/editor/useDefaultSettings'

let savedSettings: unknown = null
const server = setupServer(
  rest.patch('https://exercism.test/settings', (req, res, ctx) => {
    savedSettings = req.body

    return res(ctx.json({}))
  })
)

beforeAll(() => server.listen())
afterAll(() => server.close())

beforeEach(() => {
  localStorage.clear()
  savedSettings = null
})

test('change theme', async () => {
  render(<Editor {...buildEditor()} />)

  userEvent.click(screen.getByAltText('Settings'))
  userEvent.click(screen.getByLabelText('Dark'))

  await waitFor(() => {
    expect(screen.getByText('Theme: material-ocean')).toBeInTheDocument()
  })
})

test('change keybindings', async () => {
  render(<Editor {...buildEditor()} />)

  userEvent.click(screen.getByAltText('Settings'))
  userEvent.click(await screen.findByLabelText('Vim'))
  userEvent.click(document.body)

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
  userEvent.click(document.body)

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
    expect(screen.getByText('Wrap: off')).toBeInTheDocument()
  })
})

test('change "Tab mode"', async () => {
  render(<Editor {...buildEditor()} />)

  userEvent.click(screen.getByAltText('Settings'))
  userEvent.click(screen.getAllByLabelText('Editor')[0])

  await waitFor(() => {
    expect(screen.getByText('Tab behavior: captured')).toBeInTheDocument()
  })
})

test('remembers the chosen settings after a reload', async () => {
  const { unmount } = render(<Editor {...buildEditor()} />)

  userEvent.click(screen.getByAltText('Settings'))
  userEvent.click(screen.getAllByLabelText('Off')[0])
  userEvent.click(screen.getByLabelText('Accessibility'))

  await waitFor(() => {
    expect(screen.getByText('Tab behavior: default')).toBeInTheDocument()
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

test('saves a vimrc when vim is chosen', async () => {
  render(<Editor {...buildEditor()} />)

  userEvent.click(screen.getByAltText('Settings'))
  expect(
    screen.queryByText('manage a custom vimrc file')
  ).not.toBeInTheDocument()

  userEvent.click(await screen.findByLabelText('Vim'))
  userEvent.click(
    screen.getByRole('button', { name: 'manage a custom vimrc file' })
  )

  const textarea = await screen.findByLabelText(/Add key mappings/)
  userEvent.type(textarea, 'map <Space> <C-F>{enter}set number')
  expect(await screen.findByText('set number')).toBeInTheDocument()

  userEvent.click(screen.getByRole('button', { name: 'Save' }))

  await waitFor(() => {
    expect(savedSettings).toEqual({
      user: { vimrc: 'map <Space> <C-F>\nset number' },
    })
  })
  await waitFor(() => {
    expect(screen.queryByLabelText(/Add key mappings/)).not.toBeInTheDocument()
  })
})

test('tells keyboard users how to open the vimrc', async () => {
  render(<Editor {...buildEditor()} />)

  userEvent.click(screen.getByAltText('Settings'))
  userEvent.click(await screen.findByLabelText('Vim'))

  const row = screen.getByRole('menuitem', {
    name: /Press Enter on this row to manage your vimrc file/,
  })
  fireEvent.keyDown(row, { key: 'Enter' })

  expect(await screen.findByLabelText(/Add key mappings/)).toBeInTheDocument()
})
