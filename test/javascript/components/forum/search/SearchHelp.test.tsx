import React from 'react'
import { fireEvent, render, screen } from '@testing-library/react'
import { SearchHelp } from '@/components/forum/search/SearchHelp'

describe('SearchHelp', () => {
  it('returns the focus to its button when Escape closes it', () => {
    render(<SearchHelp />)
    const button = screen.getByRole('button', { name: 'Search tips' })
    fireEvent.click(button)
    expect(screen.getByRole('region', { name: 'Search tips' })).toBeVisible()
    expect(button).not.toHaveFocus()

    fireEvent.keyDown(document, { key: 'Escape' })

    expect(screen.queryByRole('region', { name: 'Search tips' })).toBeNull()
    expect(button).toHaveFocus()
  })

  it('lists the filters, joined by "or"', () => {
    render(<SearchHelp />)
    fireEvent.click(screen.getByRole('button', { name: 'Search tips' }))

    expect(screen.getByText('@alice or user:alice')).toBeVisible()
    expect(
      screen.getByText('status:open, closed, resolved, unresolved or noreplies')
    ).toBeVisible()
    expect(
      screen.getByText(/after: starts at the beginning of that period/)
    ).toBeVisible()
    expect(screen.getByRole('region')).toHaveTextContent(
      'Use “quotes” for a phrase, or for either word and -word to leave one out.'
    )
  })
})
