import React from 'react'
import { render, screen } from '@testing-library/react'
import '@testing-library/jest-dom/extend-expect'
import { MedianWaitTime } from '@/components/common/MedianWaitTime'

afterEach(() => {
  document.head.innerHTML = ''
})

test('shows the wait time with a tooltip', () => {
  render(<MedianWaitTime seconds={60 * 60 * 7} />)

  const time = screen.getByText('7 hours')
  expect(time).toHaveAttribute('title', 'Median wait time: 7 hours')
  expect(time).toHaveAttribute('dateTime', 'P 0D 7H 0M 0S')
})

test('shows the wait time in the page locale', () => {
  document.head.innerHTML = '<meta name="exercism-locale" content="de">'

  render(<MedianWaitTime seconds={60 * 60 * 7} />)

  expect(screen.getByText('7 Stunden')).toBeInTheDocument()
})

test('renders nothing without a wait time', () => {
  const { container } = render(<MedianWaitTime />)

  expect(container).toBeEmptyDOMElement()
})
