import React from 'react'
import { render, screen } from '@testing-library/react'
import '@testing-library/jest-dom/extend-expect'
import { NotificationsIcon } from '../../../../../app/javascript/components/dropdowns/notifications/NotificationsIcon'

test('assigns the --none variant when count is 0', async () => {
  render(<NotificationsIcon count={0} />)

  expect(screen.getByRole('button')).toHaveClass('--none')
})

test('assigns the --single-digit variant when count is from 1 to 9', async () => {
  const { rerender } = render(<NotificationsIcon count={1} />)
  expect(screen.getByRole('button')).toHaveClass('--single-digit')

  rerender(<NotificationsIcon count={7} />)
  expect(screen.getByRole('button')).toHaveClass('--single-digit')

  rerender(<NotificationsIcon count={9} />)
  expect(screen.getByRole('button')).toHaveClass('--single-digit')
})

test('assigns the --double-digit variant when count is from 10 to 99', async () => {
  const { rerender } = render(<NotificationsIcon count={10} />)
  expect(screen.getByRole('button')).toHaveClass('--double-digit')

  rerender(<NotificationsIcon count={50} />)
  expect(screen.getByRole('button')).toHaveClass('--double-digit')

  rerender(<NotificationsIcon count={99} />)
  expect(screen.getByRole('button')).toHaveClass('--double-digit')
})

test('assigns the --triple-digit variant when count is from 100+', async () => {
  const { rerender } = render(<NotificationsIcon count={100} />)
  expect(screen.getByRole('button')).toHaveClass('--triple-digit')

  rerender(<NotificationsIcon count={200} />)
  expect(screen.getByRole('button')).toHaveClass('--triple-digit')
})
