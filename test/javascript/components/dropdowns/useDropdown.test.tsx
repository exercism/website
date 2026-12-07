import React from 'react'
import { fireEvent, render, screen } from '@testing-library/react'
import '@testing-library/jest-dom/extend-expect'
import { useDropdown } from '@/components/dropdowns/useDropdown'

// Like Notifications and Reputation, this menu has no items until they load
function LoadingMenu({ items }: { items: string[] }) {
  const { buttonAttributes, itemAttributes, listAttributes } = useDropdown(
    items.length
  )

  return (
    <>
      <button {...buttonAttributes}>Open</button>
      <ul {...listAttributes}>
        {items.map((item, i) => (
          <li key={item} {...itemAttributes(i)}>
            {item}
          </li>
        ))}
      </ul>
    </>
  )
}

test('opening a menu before its items load focuses the first item once they render', async () => {
  const { rerender } = render(<LoadingMenu items={[]} />)

  fireEvent.keyDown(screen.getByRole('button', { name: 'Open' }), {
    key: 'ArrowDown',
  })

  rerender(<LoadingMenu items={['Item 1', 'Item 2']} />)

  expect(await screen.findByRole('menuitem', { name: 'Item 1' })).toHaveFocus()
})

test('pressing up on a menu with no items does not crash', () => {
  render(<LoadingMenu items={[]} />)

  expect(() =>
    fireEvent.keyDown(screen.getByRole('button', { name: 'Open' }), {
      key: 'ArrowUp',
    })
  ).not.toThrow()
})
