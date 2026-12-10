import React from 'react'
import { render, screen, waitFor } from '@testing-library/react'
import userEvent from '@testing-library/user-event'
import '@testing-library/jest-dom/extend-expect'
import ThemeToggleButton, {
  SIGNED_OUT_THEME_KEY,
} from '@/components/common/ThemeToggleButton'

beforeEach(() => {
  document.body.className = 'theme-light'
  localStorage.clear()
  window.matchMedia = jest.fn().mockImplementation(() => ({
    matches: false,
    addEventListener: jest.fn(),
    removeEventListener: jest.fn(),
  }))
})

test('signed out, switches the theme and remembers it in the browser', async () => {
  render(<ThemeToggleButton />)

  userEvent.click(screen.getByRole('button'))
  expect(document.body).toHaveClass('theme-dark')
  expect(localStorage.getItem(SIGNED_OUT_THEME_KEY)).toBe('dark')
  await waitFor(() => expect(screen.getByRole('checkbox')).toBeChecked())

  userEvent.click(screen.getByRole('button'))
  expect(document.body).toHaveClass('theme-light')
  expect(localStorage.getItem(SIGNED_OUT_THEME_KEY)).toBe('light')
})
