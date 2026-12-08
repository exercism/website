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
})
