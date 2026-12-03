import React, { useState } from 'react'
import { screen, render, fireEvent } from '@testing-library/react'
import '@testing-library/jest-dom/extend-expect'
import {
  EditorSheet,
  type SheetDetent,
} from '../../../../app/javascript/components/editor/EditorSheet'

beforeAll(() => {
  // jsdom has no layout, so nothing is ever resized
  window.ResizeObserver = class {
    observe() {}
    unobserve() {}
    disconnect() {}
  } as unknown as typeof ResizeObserver
})

const Sheet = ({ initial = 'peek' }: { initial?: SheetDetent }) => {
  const [detent, setDetent] = useState<SheetDetent>(initial)

  return (
    <EditorSheet
      detent={detent}
      onDetentChange={setDetent}
      peek={<span>3 of 9 tests failing</span>}
      tabs={<button type="button">Instructions</button>}
    >
      <p>Panel content</p>
    </EditorSheet>
  )
}

const sheet = () =>
  screen.getByRole('region', { name: 'Instructions, tests and help' })

test('rests lowered, with the panels out of reach', () => {
  render(<Sheet />)

  expect(sheet()).toHaveAttribute('data-detent', 'peek')
  expect(screen.getByText('3 of 9 tests failing')).toBeInTheDocument()
  expect(
    screen.getByRole('button', { name: 'Show the panels' })
  ).toHaveAttribute('aria-expanded', 'false')
  expect(screen.getByTestId('editor-sheet-body')).toHaveAttribute('inert')
})

test('the handle raises it to half, then full, then lowers it again', () => {
  render(<Sheet />)

  fireEvent.click(screen.getByRole('button', { name: 'Show the panels' }))
  expect(sheet()).toHaveAttribute('data-detent', 'half')
  expect(screen.getByTestId('editor-sheet-body')).not.toHaveAttribute('inert')

  fireEvent.click(screen.getByRole('button', { name: 'Expand the panels' }))
  expect(sheet()).toHaveAttribute('data-detent', 'full')

  fireEvent.click(screen.getByRole('button', { name: 'Collapse the panels' }))
  expect(sheet()).toHaveAttribute('data-detent', 'peek')
})

test('Escape lowers a raised sheet', () => {
  render(<Sheet initial="full" />)

  fireEvent.keyDown(screen.getByText('Panel content'), { key: 'Escape' })

  expect(sheet()).toHaveAttribute('data-detent', 'peek')
})

test('tapping the dimmed code lowers a full sheet to half', () => {
  render(<Sheet initial="full" />)

  fireEvent.click(screen.getByTestId('editor-sheet-scrim'))

  expect(sheet()).toHaveAttribute('data-detent', 'half')
})
