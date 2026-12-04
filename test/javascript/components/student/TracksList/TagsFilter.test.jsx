import React from 'react'
import { render, fireEvent, screen } from '@testing-library/react'
import '@testing-library/jest-dom/extend-expect'
import { TagsFilter } from '../../../../../app/javascript/components/student/tracks-list/TagsFilter'

test('hides option list when clicking "Close"', () => {
  render(
    <TagsFilter
      options={[
        {
          slug: 'paradigm',
          category: 'Paradigm',
          options: [{ value: 'oop', label: 'OOP' }],
        },
      ]}
      value={[]}
    />
  )

  fireEvent.click(screen.getByText('Filter by'))
  fireEvent.click(screen.getByText('Close'))

  expect(screen.queryByText('OOP')).not.toBeVisible()
})

test('focuses on dialog when expanded', () => {
  render(
    <TagsFilter
      options={[
        {
          slug: 'paradigm',
          category: 'Paradigm',
          options: [{ value: 'oop', label: 'OOP' }],
        },
      ]}
      value={[]}
    />
  )

  fireEvent.click(screen.getByText('Filter by'))

  expect(screen.getByRole('dialog')).toHaveFocus()
})

test('focuses on filter only after expanding and closing', () => {
  render(
    <TagsFilter
      options={[
        {
          slug: 'paradigm',
          category: 'Paradigm',
          options: [{ value: 'oop', label: 'OOP' }],
        },
      ]}
      value={[]}
    />
  )

  fireEvent.click(screen.getByText('Filter by'))
  fireEvent.click(screen.getByText('Close'))

  expect(screen.getByRole('button', { name: /filter by/i })).toHaveFocus()
})

test('does not focus on filter by default', () => {
  render(
    <TagsFilter
      options={[
        {
          slug: 'paradigm',
          category: 'Paradigm',
          options: [{ value: 'oop', label: 'OOP' }],
        },
      ]}
      value={[]}
    />
  )

  expect(screen.getByText('Filter by')).not.toHaveFocus()
})
