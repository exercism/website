import React from 'react'
import { renderToString } from 'react-dom/server'
import { hydrateRoot } from 'react-dom/client'
import { act } from 'react'
import { render, screen } from '@testing-library/react'
import '@testing-library/jest-dom/extend-expect'
import { BrowserOnly, LocalTime } from '@/inertia/BrowserOnly'

test('the server renders an empty box of the given width', () => {
  expect(
    renderToString(
      <BrowserOnly width="12ch">{() => 'from the browser'}</BrowserOnly>
    )
  ).toBe('<span style="display:inline-block;min-width:12ch">\u00a0</span>')
})

test('the server renders no value and never calls the function', () => {
  const value = jest.fn(() => 'from the browser')

  renderToString(<BrowserOnly width="12ch">{value}</BrowserOnly>)

  expect(value).not.toHaveBeenCalled()
})

test('the browser fills the box once hydrated, at the same width', () => {
  render(<BrowserOnly width="12ch">{() => 'from the browser'}</BrowserOnly>)

  const box = screen.getByText('from the browser')
  expect(box.tagName).toBe('SPAN')
  expect(box).toHaveStyle({ display: 'inline-block', minWidth: '12ch' })
})

test("hydrates the server's HTML without a mismatch", async () => {
  const element = <LocalTime dateTime="2026-12-03T08:56:35Z" format="date" />
  const container = document.createElement('div')
  container.innerHTML = renderToString(element)
  document.body.appendChild(container)
  const errors = jest.spyOn(console, 'error').mockImplementation(() => {})
  const recoverableErrors: unknown[] = []

  await act(async () => {
    hydrateRoot(container, element, {
      onRecoverableError: (error) => recoverableErrors.push(error),
    })
  })

  expect(errors).not.toHaveBeenCalled()
  expect(recoverableErrors).toEqual([])
  expect(container).toHaveTextContent('3 Dec 2026')
  errors.mockRestore()
  container.remove()
})

test('LocalTime renders a <time> element with the date, on both sides', () => {
  const element = <LocalTime dateTime="2026-12-03T08:56:35Z" format="date" />

  expect(renderToString(element)).toBe(
    '<time dateTime="2026-12-03T08:56:35Z" style="display:inline-block;min-width:10ch">\u00a0</time>'
  )

  render(element)

  const time = screen.getByText('3 Dec 2026')
  expect(time.tagName).toBe('TIME')
  expect(time).toHaveAttribute('datetime', '2026-12-03T08:56:35Z')
  expect(time).toHaveStyle({ minWidth: '10ch' })
})

test.each([
  ['monthYear', 'Dec 2026', '7ch'],
  ['date', '3 Dec 2026', '10ch'],
  ['dateTime', '3 Dec 2026, 08:56', '15ch'],
] as const)('LocalTime %s shows %s in a box of %s', (format, text, width) => {
  render(<LocalTime dateTime="2026-12-03T08:56:35Z" format={format} />)

  expect(
    screen.getByText(
      new RegExp(`^${text.replace(/\d\d:\d\d$/, '\\d\\d:\\d\\d')}$`)
    )
  ).toHaveStyle({ minWidth: width })
})

test('LocalTime fromNow shows the relative time in a box of 11ch', () => {
  render(<LocalTime dateTime="2020-01-01T00:00:00Z" format="fromNow" />)

  expect(screen.getByText(/ago$/)).toHaveStyle({ minWidth: '11ch' })
})

test('the box is 5ch wide when no width is given', () => {
  expect(
    renderToString(<BrowserOnly>{() => 'from the browser'}</BrowserOnly>)
  ).toBe('<span style="display:inline-block;min-width:5ch">\u00a0</span>')
})
