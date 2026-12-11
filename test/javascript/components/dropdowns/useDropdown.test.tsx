import React from 'react'
import { renderToString } from 'react-dom/server'
import { hydrateRoot } from 'react-dom/client'
import { act } from 'react'
import { screen } from '@testing-library/react'
import '@testing-library/jest-dom/extend-expect'
import { useDropdown } from '@/components/dropdowns/useDropdown'

function Menu() {
  const { buttonAttributes, listAttributes } = useDropdown(2)

  return (
    <>
      <button type="button" {...buttonAttributes}>
        Open
      </button>
      <ul {...listAttributes} />
    </>
  )
}

test("hydrates the server's HTML without a mismatch", async () => {
  const container = document.createElement('div')
  container.innerHTML = renderToString(<Menu />)
  document.body.appendChild(container)
  const serverId = screen.getByRole('button').getAttribute('aria-controls')
  const errors = jest.spyOn(console, 'error').mockImplementation(() => {})

  await act(async () => {
    hydrateRoot(container, <Menu />)
  })

  expect(errors).not.toHaveBeenCalled()
  expect(screen.getByRole('button')).toHaveAttribute('aria-controls', serverId)
  errors.mockRestore()
  container.remove()
})

test('the button controls the list', () => {
  const container = document.createElement('div')
  container.innerHTML = renderToString(<Menu />)
  document.body.appendChild(container)

  expect(screen.getByRole('button')).toHaveAttribute(
    'aria-controls',
    screen.getByRole('menu', { hidden: true }).id
  )
  container.remove()
})
