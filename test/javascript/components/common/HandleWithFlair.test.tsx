import React from 'react'
import { render, screen } from '@testing-library/react'
import '@testing-library/jest-dom/extend-expect'
import { HandleWithFlair } from '@/components/common/HandleWithFlair'

jest.mock('@/utils/assets', () => ({ assetUrl: (path: string) => path }))

test('shows the icon and title for a flair', () => {
  render(<HandleWithFlair handle="iHiD" flair="top_oss_contributor" />)

  const icon = screen.getByRole('img')
  expect(icon).toHaveAttribute('title', 'Top OSS contributor')
  expect(icon.getAttribute('src')).toContain('flair-top-oss-contributor')
})

test('founders and staff show the same icon as on Rails pages', () => {
  render(<HandleWithFlair handle="iHiD" flair="founder" />)

  expect(screen.getByRole('img').getAttribute('src')).toContain('staff-flair')
})

test('shows only the handle without a flair', () => {
  render(<HandleWithFlair handle="iHiD" flair={null as never} />)

  expect(screen.getByText('iHiD')).toBeInTheDocument()
  expect(screen.queryByRole('img')).not.toBeInTheDocument()
})
