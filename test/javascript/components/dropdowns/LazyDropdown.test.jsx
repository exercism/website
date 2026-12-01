import React from 'react'
import { act, fireEvent, render, screen, waitFor } from '@testing-library/react'
import '@testing-library/jest-dom/extend-expect'

// React.lazy keeps Dropdown once it has loaded, so each test loads its own copy
// of LazyDropdown to see the stand-in button again. They all share one React.
let LazyDropdown

beforeEach(() => {
  jest.isolateModules(() => {
    jest.doMock('react', () => React)
    ;({ LazyDropdown } = require('@/components/dropdowns/LazyDropdown'))
  })
})

const menuButton = { label: 'Open menu', className: 'menu', html: 'Open' }
const menuItems = [
  { html: 'Item 1', className: 'item' },
  { html: 'Item 2', className: 'item' },
]

// The real button has aria-controls; the stand-in shown while Dropdown loads
// does not.
function standInButton() {
  const button = screen.getByRole('button', { name: 'Open menu' })
  expect(button).not.toHaveAttribute('aria-controls')

  return button
}

async function realButton() {
  await waitFor(() =>
    expect(screen.getByRole('button', { name: 'Open menu' })).toHaveAttribute(
      'aria-controls'
    )
  )

  return screen.getByRole('button', { name: 'Open menu' })
}

test('a click while the menu loads opens it once loaded', async () => {
  render(<LazyDropdown menuButton={menuButton} menuItems={menuItems} />)

  fireEvent.click(standInButton())

  expect(
    await screen.findByRole('menuitem', { name: 'Item 1' })
  ).toBeInTheDocument()
})

test('a down arrow while the menu loads opens it on the first item', async () => {
  render(<LazyDropdown menuButton={menuButton} menuItems={menuItems} />)

  const button = standInButton()
  act(() => button.focus())
  fireEvent.keyDown(button, { key: 'ArrowDown', code: 'ArrowDown' })

  expect(await screen.findByRole('menuitem', { name: 'Item 1' })).toHaveFocus()
})

test('focus moves to the real button once the menu loads', async () => {
  render(<LazyDropdown menuButton={menuButton} menuItems={menuItems} />)

  const button = standInButton()
  act(() => button.focus())

  const loaded = await realButton()
  expect(loaded).not.toBe(button)
  expect(loaded).toHaveFocus()
  expect(screen.queryByRole('menu')).not.toBeInTheDocument()
})
