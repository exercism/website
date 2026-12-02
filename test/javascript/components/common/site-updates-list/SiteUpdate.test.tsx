import React from 'react'
import { render, screen } from '@testing-library/react'
import '@testing-library/jest-dom/extend-expect'
import { SiteUpdate } from '@/components/common/site-updates-list/SiteUpdate'

const buildUpdate = (numMakers: number) => ({
  track: { title: 'Ruby', iconUrl: 'https://exercism.test/ruby.svg' },
  text: 'We published a new Exercise',
  publishedAt: '2026-12-01T10:00:00Z',
  icon: { type: 'image' as const, url: 'https://exercism.test/icon.svg' },
  makers: Array.from({ length: numMakers }, (_, i) => ({
    handle: `maker-${i}`,
    avatarUrl: `https://exercism.test/avatars/${i}`,
  })),
})

test('shows every maker when there are 8 or fewer', () => {
  render(<SiteUpdate update={buildUpdate(8)} context="track" />)

  expect(screen.getAllByAltText(/^Uploaded avatar of maker-/)).toHaveLength(8)
  expect(screen.queryByText(/^\+\d+$/)).not.toBeInTheDocument()
})

test('shows 7 makers and a count of the rest when there are more than 8', () => {
  render(<SiteUpdate update={buildUpdate(18)} context="track" />)

  expect(screen.getAllByAltText(/^Uploaded avatar of maker-/)).toHaveLength(7)
  expect(screen.getByText('+11')).toBeInTheDocument()
})
