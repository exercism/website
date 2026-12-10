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

// The page renders every component in StrictMode, so the tests do too.
function renderDropdown() {
  render(
    <React.StrictMode>
      <LazyDropdown menuButton={menuButton} menuItems={menuItems} />
    </React.StrictMode>
  )
}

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
  renderDropdown()

  fireEvent.click(standInButton())

  expect(
    await screen.findByRole('menuitem', { name: 'Item 1' })
  ).toBeInTheDocument()
})

test('a down arrow while the menu loads opens it on the first item', async () => {
  renderDropdown()

  const button = standInButton()
  act(() => button.focus())
  fireEvent.keyDown(button, { key: 'ArrowDown', code: 'ArrowDown' })

  expect(await screen.findByRole('menuitem', { name: 'Item 1' })).toHaveFocus()
})

test('focus moves to the real button once the menu loads', async () => {
  renderDropdown()

  const button = standInButton()
  act(() => button.focus())

  const loaded = await realButton()
  expect(loaded).not.toBe(button)
  expect(loaded).toHaveFocus()
  expect(screen.queryByRole('menu')).not.toBeInTheDocument()
})

test('a click just after the menu has loaded, before it shows, is kept', async () => {
  renderDropdown()

  // Let Dropdown load. React holds the stand-in on screen for a moment after.
  await new Promise((resolve) => setTimeout(resolve, 0))
  const button = standInButton()

  act(() => button.focus())
  fireEvent.click(button)

  expect(
    await screen.findByRole('menuitem', { name: 'Item 1' })
  ).toBeInTheDocument()
})

test('a page can change the count beside an item', async () => {
  const { setMenuItemCount } = require('@/utils/menu-item-count')
  render(
    <LazyDropdown
      menuButton={menuButton}
      menuItems={[
        {
          html: '<a href="/messages">Messages<span class="unread-count" title="Unread">3</span></a>',
          className: 'opt messages',
        },
      ]}
    />
  )

  act(() => setMenuItemCount('messages', 1))
  fireEvent.click(await realButton())

  await screen.findByRole('menuitem')
  expect(screen.getByTitle('Unread')).toHaveTextContent('1')
})
